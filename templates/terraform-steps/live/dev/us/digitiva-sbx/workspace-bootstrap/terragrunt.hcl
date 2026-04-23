include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "remote_state" {
  path = find_in_parent_folders("remote_state.hcl")
}

dependency "workspace" {
  config_path = "../workspace"

  mock_outputs = {
    workspace_id                   = 1234567890123456
    workspace_resource_id          = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/mock-rg/providers/Microsoft.Databricks/workspaces/mock"
    workspace_url                  = "https://adb-1234567890123456.7.azuredatabricks.net"
    workspace_name                 = "dbw-digitiva-sbx-dev-us-004"
    storage_account_name           = "mockucstorage"
    storage_container_name         = "mock-uc"
    storage_account_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/mock-rg/providers/Microsoft.Storage/storageAccounts/mockucstorage"
    access_connector_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/mock-rg/providers/Microsoft.Databricks/accessConnectors/mock"
    access_connector_principal_id  = "00000000-0000-0000-0000-000000000001"
  }

  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
  mock_outputs_merge_strategy_with_state  = "shallow"
}

locals {
  env    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  config = local.env.locals.config

  secret_scope_config = yamldecode(file("${get_terragrunt_dir()}/secret-scope-config.yaml"))
  catalog_config = yamldecode(file("${get_terragrunt_dir()}/catalog-config.yaml"))
  external_location_config  = yamldecode(file("${get_terragrunt_dir()}/external-location-config.yaml"))
}

terraform {
  source = "../../../../../modules/workspace_bootstrap"
}

inputs = merge(
  local.env.inputs,
  {
    databricks_host       = dependency.workspace.outputs.workspace_url
    workspace_resource_id = dependency.workspace.outputs.workspace_resource_id

    region                  = local.config.region
    resource_group_name     = local.config.resource_group_name
    create_workspace_default_route             = try(local.config.network.workspace_default_route.enabled, false)
    workspace_route_table_name                 = local.config.network.route_table_name
    workspace_default_route_name               = try(local.config.network.workspace_default_route.name, "All-Traffic")
    workspace_default_route_next_hop_in_ip_address = try(local.config.network.workspace_default_route.next_hop_in_ip_address, null)

    storage_account_name            = dependency.workspace.outputs.storage_account_name
    storage_container_name          = dependency.workspace.outputs.storage_container_name
    access_connector_id             = dependency.workspace.outputs.access_connector_id
    access_connector_principal_id   = dependency.workspace.outputs.access_connector_principal_id

    catalog_name             = local.catalog_config.catalog.name
    catalog_managed_prefix   = try(local.catalog_config.catalog.managed_prefix, "managed")
    enable_catalog_grants    = try(local.catalog_config.catalog.enable_grants, true)
    catalog_grant_principal  = try(local.catalog_config.catalog.grant_principal, "account users")
    catalog_grant_privileges = try(local.catalog_config.catalog.grant_privileges, [
      "BROWSE",
      "USE_CATALOG",
      "CREATE_SCHEMA",
    ])

    external_location_name = local.external_location_config.external_location.name
    storage_credential_name = try(local.external_location_config.external_location.storage_credential_name, null)

    manage_access_connector_storage_rbac = try(local.external_location_config.external_location.manage_access_connector_storage_rbac, true)
    enable_external_location_grants      = try(local.external_location_config.external_location.enable_grants, true)
    external_location_owner            = try(local.external_location_config.external_location.owner, null)
    external_location_grant_principal    = try(local.external_location_config.external_location.grant_principal, "account users")
    external_location_grant_privileges   = try(local.external_location_config.external_location.grant_privileges, [
      "MANAGE",
      "READ_FILES",
      "WRITE_FILES",
      "CREATE_EXTERNAL_TABLE",
    ])

    secret_scope_name = local.secret_scope_config.secret_scope.name

    default_tags = merge(
      try(local.config.tags, {}),
      {
        Layer     = "workspace-bootstrap"
        Workspace = dependency.workspace.outputs.workspace_name
      }
    )

    cluster_policy_config_file = "${get_terragrunt_dir()}/cluster-policy-config.yaml"
    cluster_config_file        = "${get_terragrunt_dir()}/cluster-config.yaml"
    sql_warehouse_config_file  = "${get_terragrunt_dir()}/sql-warehouse-config.yaml"
    enable_clusters            = true
    enable_sql_warehouses      = true

    service_principal_sql_entitlements_application_id = try(local.config.identity.workspace_admin_service_principal_application_id, null)
    bootstrap_manage_principal                        = try(local.config.identity.platform_admin_group_name, null)
  }
)
