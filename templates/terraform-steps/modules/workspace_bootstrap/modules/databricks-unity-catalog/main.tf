locals {
  # Managed tables for this catalog; must be under an external location + credential (see workspace_bootstrap order).
  catalog_storage_root = "abfss://${var.storage_container_name}@${var.storage_account_name}.dfs.core.windows.net/${var.catalog_managed_prefix}/${var.catalog_name}/"

  bm = (
    var.bootstrap_manage_principal != null &&
    var.bootstrap_manage_principal != ""
  ) ? var.bootstrap_manage_principal : null

  catalog_manage_merged_into_primary = (
    local.bm != null && local.bm == var.catalog_grant_principal
  )

  catalog_primary_privileges = local.catalog_manage_merged_into_primary ? distinct(concat(
    var.catalog_grant_privileges,
    ["MANAGE"],
  )) : var.catalog_grant_privileges

  catalog_needs_bootstrap_grant_only = (
    local.bm != null && !var.enable_catalog_grants
  )

  catalog_needs_extra_manage_row = (
    local.bm != null &&
    var.enable_catalog_grants &&
    !local.catalog_manage_merged_into_primary
  )
}

resource "databricks_catalog" "default" {
  name         = var.catalog_name
  comment      = "Default Unity Catalog bootstrap catalog."
  storage_root = local.catalog_storage_root
}

resource "databricks_grants" "catalog" {
  count = (
    var.enable_catalog_grants || local.bm != null
  ) ? 1 : 0

  catalog = databricks_catalog.default.name

  dynamic "grant" {
    for_each = var.enable_catalog_grants ? [1] : []
    content {
      principal  = var.catalog_grant_principal
      privileges = local.catalog_primary_privileges
    }
  }

  dynamic "grant" {
    for_each = local.catalog_needs_extra_manage_row ? [1] : []
    content {
      principal  = local.bm
      privileges = ["MANAGE"]
    }
  }

  dynamic "grant" {
    for_each = local.catalog_needs_bootstrap_grant_only ? [1] : []
    content {
      principal  = local.bm
      privileges = ["MANAGE"]
    }
  }

  depends_on = [databricks_catalog.default]
}
