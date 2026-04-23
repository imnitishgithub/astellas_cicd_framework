data "azurerm_storage_account" "this" {
  name                = var.storage_account_name
  resource_group_name = var.storage_account_resource_group_name
}

data "azurerm_storage_container" "this" {
  name                 = var.storage_container_name
  storage_account_name = data.azurerm_storage_account.this.name
}

locals {
  external_url = "abfss://${data.azurerm_storage_container.this.name}@${data.azurerm_storage_account.this.name}.dfs.core.windows.net/"
  # Unity Catalog owners can manage the object; without this, grant-only MANAGE may apply after EL updates in the same run and Terraform still fails to modify the location.
  external_location_owner = coalesce(var.external_location_owner, var.external_location_grant_principal)

  bm = (
    var.bootstrap_manage_principal != null &&
    var.bootstrap_manage_principal != ""
  ) ? var.bootstrap_manage_principal : null

  el_manage_merged_into_primary = (
    local.bm != null && local.bm == var.external_location_grant_principal
  )

  el_primary_privileges = local.el_manage_merged_into_primary ? distinct(concat(
    var.external_location_grant_privileges,
    ["MANAGE"],
  )) : var.external_location_grant_privileges

  el_needs_bootstrap_grant_only = (
    local.bm != null && !var.enable_external_location_grants
  )

  el_needs_extra_manage_row = (
    local.bm != null &&
    var.enable_external_location_grants &&
    !local.el_manage_merged_into_primary
  )
}

# Unity Catalog validates the credential against ADLS using the connector's managed identity.
# That identity must have data-plane RBAC on the storage account (Storage Blob Data Contributor).
resource "azurerm_role_assignment" "access_connector_storage_blob_data_contributor" {
  count                = var.manage_access_connector_storage_rbac ? 1 : 0
  scope                = data.azurerm_storage_account.this.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.access_connector_principal_id
  principal_type       = "ServicePrincipal"
}

resource "databricks_storage_credential" "this" {
  name = var.storage_credential_name

  # Required when the credential is bound to external locations (Unity Catalog API otherwise rejects in-place updates).
  force_update = true

  azure_managed_identity {
    access_connector_id = var.access_connector_id
  }

  lifecycle {
    precondition {
      condition     = var.access_connector_id != null && var.access_connector_id != ""
      error_message = "access_connector_id must be set to the Azure resource ID of a Databricks access connector."
    }
  }

  depends_on = [azurerm_role_assignment.access_connector_storage_blob_data_contributor]
}

# Per-principal grant: does not replace other principals' grants on this credential.
resource "databricks_grant" "storage_credential_bootstrap_manage" {
  count = local.bm != null ? 1 : 0

  storage_credential = databricks_storage_credential.this.id
  principal          = local.bm
  privileges         = ["MANAGE"]

  depends_on = [databricks_storage_credential.this]
}

resource "databricks_external_location" "this" {
  name            = var.external_location_name
  url             = local.external_url
  credential_name = databricks_storage_credential.this.name
  comment         = "Bootstrap external location."
  owner           = local.external_location_owner
  force_update    = true
}

resource "databricks_grants" "external_location" {
  count = (
    var.enable_external_location_grants || local.bm != null
  ) ? 1 : 0

  external_location = databricks_external_location.this.name

  dynamic "grant" {
    for_each = var.enable_external_location_grants ? [1] : []
    content {
      principal  = var.external_location_grant_principal
      privileges = local.el_primary_privileges
    }
  }

  dynamic "grant" {
    for_each = local.el_needs_extra_manage_row ? [1] : []
    content {
      principal  = local.bm
      privileges = ["MANAGE"]
    }
  }

  dynamic "grant" {
    for_each = local.el_needs_bootstrap_grant_only ? [1] : []
    content {
      principal  = local.bm
      privileges = ["MANAGE"]
    }
  }

  depends_on = [databricks_external_location.this]
}
