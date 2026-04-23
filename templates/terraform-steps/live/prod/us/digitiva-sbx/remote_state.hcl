locals {
  env    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  config = local.env.locals.config
}

remote_state {
  backend = "azurerm"

  generate = {
    path      = "backend.generated.tf"
    if_exists = "overwrite"
  }

  config = {
    resource_group_name  = local.config.terraform_backend.resource_group_name
    storage_account_name = local.config.terraform_backend.storage_account_name
    container_name       = local.config.terraform_backend.container_name
    # One state blob per stack (workspace, workspace-bootstrap, …). dirname() would collapse siblings to one key.
    key                  = "${path_relative_to_include("root")}/terraform.tfstate" # "dev/us/digitiva-sbx/terraform.tfstate" #"${dirname(path_relative_to_include("root"))}/terraform.tfstate"
    subscription_id      = local.config.subscription_id
    use_azuread_auth     = true
  }
}
