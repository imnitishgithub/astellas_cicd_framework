resource "azurerm_private_endpoint" "ui" {
  name                = var.private_endpoint_ui_name
  location            = var.region
  resource_group_name = var.resource_group_name
  subnet_id           = var.privatelink_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.private_endpoint_ui_name}-psc"
    private_connection_resource_id = var.workspace_resource_id
    subresource_names              = ["databricks_ui_api"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }
}

resource "azurerm_private_endpoint" "auth" {
  name                = var.private_endpoint_auth_name
  location            = var.region
  resource_group_name = var.resource_group_name
  subnet_id           = var.privatelink_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.private_endpoint_auth_name}-psc"
    private_connection_resource_id = var.workspace_resource_id
    subresource_names              = ["browser_authentication"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }

  depends_on = [
    azurerm_private_endpoint.ui
  ]
}

resource "azurerm_private_endpoint" "backend" {
  name                = var.private_endpoint_backend_name
  location            = var.region
  resource_group_name = var.resource_group_name
  subnet_id           = var.privatelink_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.private_endpoint_backend_name}-psc"
    private_connection_resource_id = var.workspace_resource_id
    subresource_names              = ["databricks_ui_api"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }

  depends_on = [
    azurerm_private_endpoint.auth
  ]
}
