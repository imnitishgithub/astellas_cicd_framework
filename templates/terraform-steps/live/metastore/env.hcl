locals {
  config = yamldecode(file("${get_terragrunt_dir()}/config.yaml"))
}

inputs = {
  subscription_id       = local.config.subscription_id
  databricks_account_id = local.config.databricks_account_id
}
