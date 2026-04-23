variable "subscription_id" {
  type = string
}

variable "databricks_account_id" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "storage_account_name" {
  description = "Globally unique ADLS Gen2 storage account name (Unity Catalog root storage)."
  type        = string
}

variable "storage_container_name" {
  description = "Blob container for UC paths (external location / catalog managed prefix)."
  type        = string
}

variable "storage_account_tier" {
  type    = string
  default = "Standard"
}

variable "storage_account_replication_type" {
  type    = string
  default = "LRS"
}

variable "access_connector_name" {
  description = "Azure Databricks access connector name in the workspace resource group."
  type        = string
}

variable "workspace_name" {
  type = string
}

variable "region" {
  type = string
}

variable "pricing_tier" {
  type = string

  validation {
    condition     = lower(var.pricing_tier) == "premium"
    error_message = "This module requires pricing_tier = premium."
  }
}

variable "managed_resource_group_name" {
  type = string
}

variable "vnet_name" {
  type = string
}

variable "public_subnet_name" {
  type = string
}

variable "private_subnet_name" {
  type = string
}

variable "privatelink_subnet_name" {
  type = string
}

variable "privatelink_subnet_cidr" {
  type = list(string)
}

variable "public_network_access_enabled" {
  type = bool
}

variable "network_security_group_rules_required" {
  type = string

  validation {
    condition     = contains(["AllRules", "NoAzureDatabricksRules"], var.network_security_group_rules_required)
    error_message = "network_security_group_rules_required must be AllRules or NoAzureDatabricksRules."
  }
}

variable "no_public_ip" {
  type = bool
}

variable "private_endpoint_ui_name" {
  type = string
}

variable "private_endpoint_auth_name" {
  type = string
}

variable "private_endpoint_backend_name" {
  type = string
}

variable "public_subnet_service_endpoints" {
  type    = list(string)
  default = []
}

variable "private_subnet_service_endpoints" {
  type    = list(string)
  default = []
}

variable "private_endpoint_network_policies" {
  type    = string
  default = "Disabled"

  validation {
    condition     = contains(["Enabled", "Disabled"], var.private_endpoint_network_policies)
    error_message = "private_endpoint_network_policies must be Enabled or Disabled."
  }
}

variable "create_workspace_route_table" {
  type    = bool
  default = false
}

variable "route_table_name" {
  type    = string
  default = "rt-digitiva-sbx-dev-eus-001"
}

variable "route_table_routes" {
  type = map(object({
    address_prefix         = string
    next_hop_type          = string
    next_hop_in_ip_address = optional(string)
  }))

  default = {}
}

variable "private_dns_zone_mode" {
  type = string

  validation {
    condition     = contains(["create", "existing"], lower(var.private_dns_zone_mode))
    error_message = "private_dns_zone_mode must be create or existing."
  }
}

variable "private_dns_zone_name" {
  type = string
}

variable "private_dns_zone_resource_group_name" {
  type    = string
  default = null
}

variable "metastore_id" {
  type = string
}

variable "platform_admin_group_name" {
  type = string
}

variable "workspace_admin_service_principal_application_id" {
  description = "Optional Azure AD application (client) ID of a Databricks account service principal (e.g. Terraform/CI app registration). When set, grants workspace ADMIN via account API. The SP must already exist in the Databricks account."
  type        = string
  nullable    = true
  default     = null
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "vnet_cidr" {
  type = list(string)
}

variable "public_subnet_cidr" {
  type = list(string)
}

variable "private_subnet_cidr" {
  type = list(string)
}
