module "adls_storage" {
  source = "./modules/adls-storage"

  resource_group_name      = var.resource_group_name
  location                 = var.region
  storage_account_name     = var.storage_account_name
  container_name           = var.storage_container_name
  account_tier             = var.storage_account_tier
  account_replication_type = var.storage_account_replication_type
  tags                     = var.tags
}

module "access_connector" {
  source = "./modules/access-connector"

  name                = var.access_connector_name
  resource_group_name = var.resource_group_name
  location            = var.region
  tags                = var.tags
}

module "vnet" {
  source = "./modules/vnet"

  resource_group_name               = var.resource_group_name
  region                            = var.region
  vnet_name                         = var.vnet_name
  vnet_cidr                         = var.vnet_cidr
  public_subnet_name                = var.public_subnet_name
  public_subnet_cidr                = var.public_subnet_cidr
  private_subnet_name               = var.private_subnet_name
  private_subnet_cidr               = var.private_subnet_cidr
  privatelink_subnet_name           = var.privatelink_subnet_name
  privatelink_subnet_cidr           = var.privatelink_subnet_cidr
  public_subnet_service_endpoints   = var.public_subnet_service_endpoints
  private_subnet_service_endpoints  = var.private_subnet_service_endpoints
  private_endpoint_network_policies = var.private_endpoint_network_policies
  tags                              = var.tags
}

module "route_table" {
  source = "./modules/route_table"

  resource_group_name          = var.resource_group_name
  region                       = var.region
  tags                         = var.tags
  create_workspace_route_table = var.create_workspace_route_table
  route_table_name             = var.route_table_name
  route_table_routes           = var.route_table_routes
  public_subnet_id             = module.vnet.public_subnet_id
  private_subnet_id            = module.vnet.private_subnet_id
}

module "workspace" {
  source = "./modules/workspace"

  resource_group_name                   = var.resource_group_name
  workspace_name                        = var.workspace_name
  region                                = var.region
  pricing_tier                          = var.pricing_tier
  managed_resource_group_name           = var.managed_resource_group_name
  vnet_name                             = var.vnet_name
  public_subnet_name                    = var.public_subnet_name
  private_subnet_name                   = var.private_subnet_name
  public_network_access_enabled         = var.public_network_access_enabled
  network_security_group_rules_required = var.network_security_group_rules_required
  no_public_ip                          = var.no_public_ip
  tags                                  = var.tags
  vnet_id                               = module.vnet.vnet_id
  public_network_security_group_id      = module.vnet.public_network_security_group_id
  private_network_security_group_id     = module.vnet.private_network_security_group_id
  vnet_location                         = module.vnet.vnet_location
}

module "private_dns" {
  source = "./modules/private_dns"

  resource_group_name                  = var.resource_group_name
  vnet_name                            = var.vnet_name
  vnet_id                              = module.vnet.vnet_id
  private_dns_zone_mode                = var.private_dns_zone_mode
  private_dns_zone_name                = var.private_dns_zone_name
  private_dns_zone_resource_group_name = var.private_dns_zone_resource_group_name
  tags                                 = var.tags
}

module "private_endpoint" {
  source = "./modules/private_endpoint"

  resource_group_name           = var.resource_group_name
  region                        = var.region
  tags                          = var.tags
  privatelink_subnet_id         = module.vnet.privatelink_subnet_id
  workspace_resource_id         = module.workspace.workspace_resource_id
  private_dns_zone_id           = module.private_dns.private_dns_zone_id
  private_endpoint_ui_name      = var.private_endpoint_ui_name
  private_endpoint_auth_name    = var.private_endpoint_auth_name
  private_endpoint_backend_name = var.private_endpoint_backend_name

  depends_on = [module.private_dns]
}

module "metastore_assignment" {
  source = "./modules/metastore_assignment"

  providers = {
    databricks.account = databricks.account
  }

  workspace_id = module.workspace.workspace_id
  metastore_id = var.metastore_id
}

module "workspace_group_assignment" {
  source = "./modules/workspace_group_assignment"

  providers = {
    databricks.account = databricks.account
  }

  workspace_id                                     = module.workspace.workspace_id
  platform_admin_group_name                        = var.platform_admin_group_name
  workspace_admin_service_principal_application_id = var.workspace_admin_service_principal_application_id
}
