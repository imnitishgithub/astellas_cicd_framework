variable "resource_group_name" {
  type = string
}

variable "vnet_name" {
  type = string
}

variable "vnet_id" {
  type = string
}

variable "private_dns_zone_mode" {
  type = string

  validation {
    condition     = contains(["create", "existing"], lower(var.private_dns_zone_mode))
    error_message = "private_dns_zone_mode must be create or existing."
  }
}

variable "private_dns_zone_name" {
  type = string
}

variable "private_dns_zone_resource_group_name" {
  type    = string
  default = null
}

variable "tags" {
  type    = map(string)
  default = {}
}
