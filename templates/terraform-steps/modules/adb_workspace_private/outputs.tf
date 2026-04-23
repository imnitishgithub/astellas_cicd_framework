output "storage_account_name" {
  description = "ADLS Gen2 storage account used as Unity Catalog storage root."
  value       = module.adls_storage.storage_account_name
}

output "storage_account_id" {
  description = "Azure resource ID of the ADLS Gen2 storage account."
  value       = module.adls_storage.storage_account_id
}

output "storage_container_name" {
  description = "Blob container name inside the UC storage account."
  value       = module.adls_storage.container_name
}

output "access_connector_id" {
  description = "Azure resource ID of the Databricks access connector (for UC storage credentials / metastore)."
  value       = module.access_connector.access_connector_id
}

output "access_connector_principal_id" {
  description = "Object (principal) ID of the access connector managed identity."
  value       = module.access_connector.principal_id
}

output "workspace_name" {
  value = module.workspace.workspace_name
}

output "workspace_id" {
  value = module.workspace.workspace_id
}

output "workspace_resource_id" {
  value = module.workspace.workspace_resource_id
}

output "workspace_url" {
  value = module.workspace.workspace_url
}

output "private_endpoint_ids" {
  value = module.private_endpoint.private_endpoint_ids
}

output "private_dns_zone_id" {
  value = module.private_dns.private_dns_zone_id
}
