resource "azurerm_route_table" "workspace" {
  count = var.create_workspace_route_table ? 1 : 0

  name                = var.route_table_name
  location            = var.region
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_route" "workspace" {
  for_each = var.create_workspace_route_table ? var.route_table_routes : {}

  name                   = each.key
  resource_group_name    = var.resource_group_name
  route_table_name       = azurerm_route_table.workspace[0].name
  address_prefix         = each.value.address_prefix
  next_hop_type          = each.value.next_hop_type
  next_hop_in_ip_address = try(each.value.next_hop_in_ip_address, null)
}

resource "azurerm_subnet_route_table_association" "public" {
  count = var.create_workspace_route_table ? 1 : 0

  subnet_id      = var.public_subnet_id
  route_table_id = azurerm_route_table.workspace[0].id
}

resource "azurerm_subnet_route_table_association" "private" {
  count = var.create_workspace_route_table ? 1 : 0

  subnet_id      = var.private_subnet_id
  route_table_id = azurerm_route_table.workspace[0].id
}
