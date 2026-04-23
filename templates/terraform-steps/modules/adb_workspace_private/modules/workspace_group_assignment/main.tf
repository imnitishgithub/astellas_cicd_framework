locals {
  grant_workspace_admin_to_sp = (
    var.workspace_admin_service_principal_application_id != null &&
    var.workspace_admin_service_principal_application_id != ""
  )
}

data "databricks_group" "platform_admin" {
  provider     = databricks.account
  display_name = var.platform_admin_group_name
}

resource "databricks_mws_permission_assignment" "platform_admin_workspace_admin" {
  provider     = databricks.account
  workspace_id = var.workspace_id
  principal_id = data.databricks_group.platform_admin.id
  permissions  = ["ADMIN"]
}

data "databricks_service_principal" "workspace_admin" {
  count = local.grant_workspace_admin_to_sp ? 1 : 0

  provider       = databricks.account
  application_id = var.workspace_admin_service_principal_application_id
}

resource "databricks_mws_permission_assignment" "service_principal_workspace_admin" {
  count = local.grant_workspace_admin_to_sp ? 1 : 0

  provider     = databricks.account
  workspace_id = var.workspace_id
  principal_id = data.databricks_service_principal.workspace_admin[0].id
  permissions  = ["ADMIN"]
}