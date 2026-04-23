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

variable "create_workspace_route_table" {
  type    = bool
  default = false
}

variable "route_table_name" {
  type    = string
  default = "rt-digitiva-sbx-dev-eus-001"
}

variable "route_table_routes" {
  type = map(object({
    address_prefix         = string
    next_hop_type          = string
    next_hop_in_ip_address = optional(string)
  }))

  default = {}
}

variable "public_subnet_id" {
  type = string
}

variable "private_subnet_id" {
  type = string
}
