variable "resource_group_name" {
  type = string
}

variable "region" {
  type = string
}

variable "vnet_name" {
  type = string
}

variable "vnet_cidr" {
  type = list(string)
}

variable "public_subnet_name" {
  type = string
}

variable "public_subnet_cidr" {
  type = list(string)
}

variable "private_subnet_name" {
  type = string
}

variable "private_subnet_cidr" {
  type = list(string)
}

variable "privatelink_subnet_name" {
  type = string
}

variable "privatelink_subnet_cidr" {
  type = list(string)
}

variable "public_subnet_service_endpoints" {
  type    = list(string)
  default = []
}

variable "private_subnet_service_endpoints" {
  type    = list(string)
  default = []
}

variable "private_endpoint_network_policies" {
  type = string

  validation {
    condition     = contains(["Enabled", "Disabled"], var.private_endpoint_network_policies)
    error_message = "private_endpoint_network_policies must be Enabled or Disabled."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
