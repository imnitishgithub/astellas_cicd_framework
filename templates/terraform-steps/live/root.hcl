# Remote state is defined per environment via include "remote_state"
# (live/dev|prod/us/digitiva-sbx/remote_state.hcl or live/metastore/remote_state.hcl)
# so dev and prod use their own storage account, resource group, and container.

generate "providers" {
  path      = "providers.generated.tf"
  if_exists = "overwrite"
  contents  = <<EOF
provider "azurerm" {
  subscription_id = var.subscription_id
  resource_provider_registrations = "none"
  features {}
}

provider "databricks" {
  alias      = "account"
  host       = "https://accounts.azuredatabricks.net"
  account_id = var.databricks_account_id
}
EOF
}
