variable "workspace_id" {
  type = number
}

variable "platform_admin_group_name" {
  type = string
}

variable "workspace_admin_service_principal_application_id" {
  description = "Optional Azure AD application (client) ID of a Databricks account service principal. When set, that principal receives workspace ADMIN in addition to platform_admin_group_name."
  type        = string
  nullable    = true
  default     = null
}