provider "databricks" {
  host = var.databricks_host

  # Let provider auto-select auth from environment/context.
  # This supports service principal auth in CI and Azure CLI locally.
  azure_workspace_resource_id = var.workspace_resource_id
}

locals {
  grant_sp_sql_entitlements = (
    var.service_principal_sql_entitlements_application_id != null &&
    var.service_principal_sql_entitlements_application_id != ""
  )
}

# Account-level APIs cannot manage entitlements on Azure; requires this workspace-scoped provider.
# Without databricks_sql_access, service principals hit "not authorized to use or monitor" on SQL warehouses.
data "databricks_service_principal" "sql_entitlements" {
  count = local.grant_sp_sql_entitlements ? 1 : 0

  application_id = var.service_principal_sql_entitlements_application_id
}

resource "databricks_entitlements" "service_principal_sql" {
  count = local.grant_sp_sql_entitlements ? 1 : 0

  service_principal_id  = data.databricks_service_principal.sql_entitlements[0].id
  databricks_sql_access = true
  workspace_access      = true
}

resource "azurerm_route" "workspace_default" {
  count = var.create_workspace_default_route ? 1 : 0

  name                   = var.workspace_default_route_name
  resource_group_name    = var.resource_group_name
  route_table_name       = var.workspace_route_table_name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = var.workspace_default_route_next_hop_in_ip_address

  lifecycle {
    precondition {
      condition = (
        var.workspace_route_table_name != null &&
        var.workspace_default_route_next_hop_in_ip_address != null
      )
      error_message = "workspace_route_table_name and workspace_default_route_next_hop_in_ip_address are required when create_workspace_default_route is true."
    }
  }
}

module "external_location" {
  source = "./modules/databricks-external-location"

  external_location_name               = var.external_location_name
  storage_account_name                 = var.storage_account_name
  storage_account_resource_group_name  = var.resource_group_name
  storage_container_name               = var.storage_container_name
  storage_credential_name              = coalesce(var.storage_credential_name, "${var.external_location_name}_cred")
  access_connector_id                  = var.access_connector_id
  access_connector_principal_id        = var.access_connector_principal_id
  manage_access_connector_storage_rbac = var.manage_access_connector_storage_rbac
  enable_external_location_grants      = var.enable_external_location_grants
  external_location_grant_principal    = var.external_location_grant_principal
  external_location_grant_privileges   = var.external_location_grant_privileges
  external_location_owner              = var.external_location_owner
  bootstrap_manage_principal           = var.bootstrap_manage_principal
}

module "unity_catalog" {
  source = "./modules/databricks-unity-catalog"

  catalog_name               = var.catalog_name
  storage_account_name       = var.storage_account_name
  storage_container_name     = var.storage_container_name
  catalog_managed_prefix     = var.catalog_managed_prefix
  enable_catalog_grants      = var.enable_catalog_grants
  catalog_grant_principal    = var.catalog_grant_principal
  catalog_grant_privileges   = var.catalog_grant_privileges
  bootstrap_manage_principal = var.bootstrap_manage_principal

  depends_on = [module.external_location]
}

module "cluster_policy" {
  source = "./modules/databricks-cluster-policy"

  cluster_policies = local.cluster_policies
}

 module "cluster" {
   source = "./modules/databricks-cluster"

   clusters           = var.enable_clusters ? local.clusters : tomap({})
   cluster_policy_ids = module.cluster_policy.cluster_policy_ids
   default_tags       = var.default_tags
 }
 
 module "sql_warehouse" {
   source = "./modules/databricks-sql-warehouse"

   sql_warehouses = var.enable_sql_warehouses ? local.sql_warehouses : tomap({})
   default_tags   = var.default_tags
 }

module "secret_scope" {
  source = "./modules/databricks-secret-scope"

  secret_scope_name          = var.secret_scope_name
  bootstrap_manage_principal = var.bootstrap_manage_principal
}