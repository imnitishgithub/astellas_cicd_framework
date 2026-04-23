include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "remote_state" {
  path = find_in_parent_folders("remote_state.hcl")
}

locals {
  env                     = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  config                  = local.env.locals.config
  adls_config             = yamldecode(file("${get_terragrunt_dir()}/adls-storage-config.yaml"))
  access_connector_config = yamldecode(file("${get_terragrunt_dir()}/access-connector-config.yaml"))
}

terraform {
  source = "../../../../../modules/adb_workspace_private"
}

# remote_state {
#   backend = "azurerm"
# 
#   generate = {
#     path      = "backend.generated.tf"
#     if_exists = "overwrite"
#   }
# 
#   config = {
#     resource_group_name  = local.config.terraform_backend.resource_group_name
#     storage_account_name = local.config.terraform_backend.storage_account_name
#     container_name       = local.config.terraform_backend.container_name
#     key                  = "dev/us/digitiva-sbx/terraform.tfstate"
#     subscription_id      = local.config.subscription_id
#     use_azuread_auth     = true
#   }
# }

inputs = merge(
  local.env.inputs,
  {
    resource_group_name                   = local.config.resource_group_name
    workspace_name                        = local.config.workspace_name
    region                                = local.config.region
    pricing_tier                          = local.config.pricing_tier
    managed_resource_group_name           = local.config.managed_resource_group_name

    vnet_name                             = local.config.network.vnet_name
    public_subnet_name                    = local.config.network.public_subnet_name
    private_subnet_name                   = local.config.network.private_subnet_name
    privatelink_subnet_name               = local.config.network.privatelink_subnet_name

    vnet_cidr                             = local.config.network.vnet_cidr
    public_subnet_cidr                    = local.config.network.public_subnet_cidr
    private_subnet_cidr                   = local.config.network.private_subnet_cidr
    privatelink_subnet_cidr               = local.config.network.privatelink_subnet_cidr

    public_subnet_service_endpoints       = local.config.network.public_subnet_service_endpoints
    private_subnet_service_endpoints      = local.config.network.private_subnet_service_endpoints
    private_endpoint_network_policies     = local.config.network.private_endpoint_network_policies

    public_network_access_enabled         = local.config.network.public_network_access_enabled
    network_security_group_rules_required = local.config.network.network_security_group_rules_required
    no_public_ip                          = local.config.network.no_public_ip
    create_workspace_route_table          = local.config.network.create_workspace_route_table
    route_table_name                      = local.config.network.route_table_name
    route_table_routes                    = local.config.network.route_table_routes

    private_endpoint_ui_name              = local.config.private_endpoints.ui_name
    private_endpoint_auth_name            = local.config.private_endpoints.auth_name
    private_endpoint_backend_name         = local.config.private_endpoints.backend_name

    private_dns_zone_mode                 = local.config.private_dns.mode
    private_dns_zone_name                 = local.config.private_dns.name
    private_dns_zone_resource_group_name  = local.config.private_dns.resource_group_name

    metastore_id                          = local.config.unity_catalog.metastore_id
    platform_admin_group_name             = local.config.identity.platform_admin_group_name
    workspace_admin_service_principal_application_id = try(local.config.identity.workspace_admin_service_principal_application_id, null)

    storage_account_name             = local.adls_config.storage_account.name
    storage_container_name           = local.adls_config.storage_account.container_name
    storage_account_tier             = try(local.adls_config.storage_account.account_tier, "Standard")
    storage_account_replication_type = try(local.adls_config.storage_account.account_replication_type, "LRS")
    access_connector_name            = local.access_connector_config.access_connector.name

    tags                                  = local.config.tags
  }
)