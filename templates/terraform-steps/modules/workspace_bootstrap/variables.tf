variable "subscription_id" {
  description = "Azure subscription ID (required by generated root azurerm provider)"
  type        = string
}

variable "databricks_account_id" {
  description = "Databricks account ID (required by generated root account provider)"
  type        = string
}

variable "databricks_host" {
  description = "Workspace URL for workspace-level Databricks provider"
  type        = string
}

variable "workspace_resource_id" {
  description = "Azure resource ID of the Databricks workspace (used for Azure AD auth)"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group of the ADLS account (created in the workspace stack) — used for external location RBAC scope."
  type        = string
}

variable "create_workspace_default_route" {
  description = "If true, add 0.0.0.0/0 VirtualAppliance route to the workspace route table."
  type        = bool
  default     = false
}

variable "workspace_route_table_name" {
  description = "Workspace route table name where the default route is added."
  type        = string
  nullable    = true
  default     = null
}

variable "workspace_default_route_name" {
  description = "Name of the workspace default route entry."
  type        = string
  default     = "All-Traffic"
}

variable "workspace_default_route_next_hop_in_ip_address" {
  description = "Virtual appliance IP used for the workspace default route."
  type        = string
  nullable    = true
  default     = null
}

variable "region" {
  description = "Azure region (e.g. eastus) — used for workspace default route and tagging context."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique ADLS Gen2 storage account name"
  type        = string
}

variable "storage_container_name" {
  description = "Blob container used for Unity Catalog external location and catalog managed paths (must match the container created in the workspace stack)."
  type        = string
}

variable "access_connector_id" {
  description = "Azure resource ID of the Databricks access connector created in the workspace stack."
  type        = string
}

variable "access_connector_principal_id" {
  description = "Object ID of the access connector managed identity (for Storage Blob Data Contributor when manage_access_connector_storage_rbac is true)."
  type        = string
}

variable "catalog_name" {
  description = "Unity Catalog catalog name to create"
  type        = string
}

variable "catalog_managed_prefix" {
  description = "Path prefix inside the container for managed catalog data (separate from external location root)"
  type        = string
  default     = "managed"
}

variable "external_location_name" {
  description = "Unity Catalog external location name"
  type        = string
}

variable "storage_credential_name" {
  description = "Databricks storage credential name; if null, defaults to \"<external_location_name>_cred\""
  type        = string
  nullable    = true
  default     = null
}

variable "manage_access_connector_storage_rbac" {
  description = "If true, Terraform assigns Storage Blob Data Contributor to the access connector MI on the ADLS account (requires Owner/UAA on Terraform identity). If false, assign manually before apply."
  type        = bool
  default     = true
}

variable "enable_external_location_grants" {
  description = "If true, apply databricks_grants on the external location for external_location_grant_principal."
  type        = bool
  default     = true
}

variable "external_location_grant_principal" {
  description = "Databricks group to grant external location privileges (e.g. account users)."
  type        = string
  default     = "account users"
}

variable "external_location_owner" {
  description = "Unity Catalog owner for the external location; null uses external_location_grant_principal."
  type        = string
  nullable    = true
  default     = null
}

variable "external_location_grant_privileges" {
  description = "Unity Catalog privileges for the external location. MANAGE is required for Terraform to update the location in place (see external-location module comments)."
  type        = list(string)
  default = [
    "MANAGE",
    "READ_FILES",
    "WRITE_FILES",
    "CREATE_EXTERNAL_TABLE",
  ]
}

variable "enable_catalog_grants" {
  description = "If true, apply databricks_grants on the catalog for catalog_grant_principal."
  type        = bool
  default     = true
}

variable "catalog_grant_principal" {
  description = "Databricks group to grant catalog privileges (e.g. account users)."
  type        = string
  default     = "account users"
}

variable "catalog_grant_privileges" {
  description = "Catalog-level UC privileges only. Do not use CREATE_TABLE/CREATE_VIEW here (use schema grants)."
  type        = list(string)
  default = [
    "BROWSE",
    "USE_CATALOG",
    "CREATE_SCHEMA",
  ]
}

variable "secret_scope_name" {
  description = "Databricks secret scope name"
  type        = string
}

variable "default_tags" {
  description = "Common tags applied to supported bootstrap resources"
  type        = map(string)
  default     = {}
}

variable "cluster_policy_config_file" {
  description = "Path to cluster policy YAML config"
  type        = string
}

variable "cluster_config_file" {
  description = "Path to cluster YAML config"
  type        = string
}

variable "enable_clusters" {
  description = "If true, manage Databricks clusters from cluster_config_file."
  type        = bool
  default     = true
}

variable "sql_warehouse_config_file" {
  description = "Path to SQL warehouse YAML config"
  type        = string
}

variable "enable_sql_warehouses" {
  description = "If true, manage Databricks SQL warehouses from sql_warehouse_config_file."
  type        = bool
  default     = true
}

variable "service_principal_sql_entitlements_application_id" {
  description = "Optional Entra application ID of a service principal in this workspace. When set, grants databricks_sql_access and workspace_access via databricks_entitlements (requires workspace-level provider). Use the same ID as the CI/deployment SP that manages SQL warehouses."
  type        = string
  default     = null
}

variable "bootstrap_manage_principal" {
  description = "Optional workspace group display name (e.g. ROL_Platform_Admin) receiving Unity Catalog MANAGE on catalog, external location, and storage credential, plus MANAGE on the secret scope. Cluster policies are not changed (workspace permission model differs)."
  type        = string
  nullable    = true
  default     = null
}
