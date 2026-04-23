output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "vnet_location" {
  value = azurerm_virtual_network.this.location
}

output "public_subnet_id" {
  value = azurerm_subnet.public.id
}

output "private_subnet_id" {
  value = azurerm_subnet.private.id
}

output "privatelink_subnet_id" {
  value = azurerm_subnet.privatelink.id
}

# Values passed to azurerm_databricks_workspace custom_parameters (subnet–NSG association resource IDs).
output "public_network_security_group_id" {
  value = azurerm_subnet_network_security_group_association.public.id
}

output "private_network_security_group_id" {
  value = azurerm_subnet_network_security_group_association.private.id
}
