variable "secret_scope_name" {
  description = "Databricks secret scope name"
  type        = string
}

variable "bootstrap_manage_principal" {
  description = "Optional group display name receiving MANAGE on the secret scope."
  type        = string
  nullable    = true
  default     = null
}
