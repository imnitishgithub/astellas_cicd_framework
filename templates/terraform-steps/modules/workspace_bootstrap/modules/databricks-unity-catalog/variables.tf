variable "catalog_name" {
  description = "Unity Catalog catalog name to create"
  type        = string
}

variable "storage_account_name" {
  description = "ADLS Gen2 storage account used as managed storage root for the catalog"
  type        = string
}

variable "storage_container_name" {
  description = "Container name within the storage account for managed catalog data"
  type        = string
}

variable "catalog_managed_prefix" {
  description = "Path prefix inside the container for this catalog (avoids colliding with external location root)"
  type        = string
  default     = "managed"
}

variable "enable_catalog_grants" {
  description = "If true, grants Unity Catalog privileges on the catalog to catalog_grant_principal (needed for visibility in Data Explorer)."
  type        = bool
  default     = true
}

variable "catalog_grant_principal" {
  description = "Databricks group name to receive privileges on the catalog (e.g. account users)."
  type        = string
  default     = "account users"
}

variable "catalog_grant_privileges" {
  description = "Catalog-level UC privileges only (BROWSE, USE_CATALOG, CREATE_SCHEMA). Table/view/volume privileges belong on SCHEMA, not CATALOG."
  type        = list(string)
  default = [
    "BROWSE",
    "USE_CATALOG",
    "CREATE_SCHEMA",
  ]
}

variable "bootstrap_manage_principal" {
  description = "Optional group display name receiving MANAGE on the catalog (Unity Catalog)."
  type        = string
  nullable    = true
  default     = null
}
