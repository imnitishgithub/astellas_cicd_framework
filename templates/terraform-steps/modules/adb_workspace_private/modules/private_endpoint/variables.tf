variable "resource_group_name" {
  type = string
}

variable "region" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "privatelink_subnet_id" {
  type = string
}

variable "workspace_resource_id" {
  type = string
}

variable "private_dns_zone_id" {
  type = string
}

variable "private_endpoint_ui_name" {
  type = string
}

variable "private_endpoint_auth_name" {
  type = string
}

variable "private_endpoint_backend_name" {
  type = string
}
