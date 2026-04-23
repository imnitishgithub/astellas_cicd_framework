output "private_endpoint_ids" {
  value = {
    ui      = azurerm_private_endpoint.ui.id
    auth    = azurerm_private_endpoint.auth.id
    backend = azurerm_private_endpoint.backend.id
  }
}
