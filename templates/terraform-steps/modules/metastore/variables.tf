variable "subscription_id" {
  type = string
}

variable "databricks_account_id" {
  type = string
}

variable "metastore_name" {
  type = string
}

variable "region" {
  type        = string
  description = "Cloud region for the metastore (e.g. eastus)."
}

variable "storage_root" {
  type        = string
  default     = null
  nullable    = true
  description = "Optional ADLS Gen2 abfss:// URI used as the metastore root."
}

variable "force_destroy" {
  type        = bool
  default     = false
  description = "Allow Terraform to delete the metastore even if it is not empty."
}

variable "owner" {
  type        = string
  default     = null
  description = "Optional Unity Catalog owner for the metastore."
}

variable "delta_sharing_scope" {
  type        = string
  default     = null
  description = "Optional Delta Sharing scope for the metastore. Valid values: INTERNAL or INTERNAL_AND_EXTERNAL."

  validation {
    condition = (
      var.delta_sharing_scope == null ||
      contains(["INTERNAL", "INTERNAL_AND_EXTERNAL"], var.delta_sharing_scope)
    )
    error_message = "delta_sharing_scope must be null, INTERNAL, or INTERNAL_AND_EXTERNAL."
  }
}

variable "delta_sharing_organization_name" {
  type        = string
  default     = null
  description = "Optional Delta Sharing organization name for Databricks-to-Databricks sharing."
}

variable "delta_sharing_recipient_token_lifetime_in_seconds" {
  type        = number
  default     = null
  description = "Optional token lifetime in seconds for Delta Sharing recipients."
}

variable "metastore_data_access_name" {
  type        = string
  default     = "default"
  description = "Name for the default metastore data access configuration when using an access connector."
}

variable "access_connector_resource_id" {
  type        = string
  default     = null
  description = "Azure Databricks Access Connector Azure resource ID for default managed identity data access. Leave null to skip databricks_metastore_data_access."
}
