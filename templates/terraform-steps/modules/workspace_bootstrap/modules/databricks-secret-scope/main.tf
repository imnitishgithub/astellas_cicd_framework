resource "databricks_secret_scope" "this" {
  name = var.secret_scope_name
}

resource "databricks_secret_acl" "bootstrap_manage" {
  count = (
    var.bootstrap_manage_principal != null &&
    var.bootstrap_manage_principal != ""
  ) ? 1 : 0

  scope      = databricks_secret_scope.this.name
  principal  = var.bootstrap_manage_principal
  permission = "MANAGE"

  depends_on = [databricks_secret_scope.this]
}
