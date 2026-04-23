locals {
  create_private_dns_zone = lower(var.private_dns_zone_mode) == "create"

  dns_zone_rg_name = coalesce(
    var.private_dns_zone_resource_group_name,
    var.resource_group_name
  )
}

resource "azurerm_private_dns_zone" "databricks" {
  count               = local.create_private_dns_zone ? 1 : 0
  name                = var.private_dns_zone_name
  resource_group_name = local.dns_zone_rg_name
  tags                = var.tags
}

data "azurerm_private_dns_zone" "databricks" {
  count               = local.create_private_dns_zone ? 0 : 1
  name                = var.private_dns_zone_name
  resource_group_name = local.dns_zone_rg_name
}

resource "azurerm_private_dns_zone_virtual_network_link" "databricks" {
  name                  = "${var.vnet_name}-adb-plink"
  resource_group_name   = local.dns_zone_rg_name
  private_dns_zone_name = local.create_private_dns_zone ? azurerm_private_dns_zone.databricks[0].name : data.azurerm_private_dns_zone.databricks[0].name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

locals {
  private_dns_zone_id = local.create_private_dns_zone ? azurerm_private_dns_zone.databricks[0].id : data.azurerm_private_dns_zone.databricks[0].id
}
