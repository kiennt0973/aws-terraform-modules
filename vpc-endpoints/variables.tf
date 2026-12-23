variable "tags" {
  description = "Additional tags applied to taggable resources."
  type        = map(string)
  default     = {}
}

variable "vpc_id" {
  type = string
}

variable "region" {
  type = string
}

variable "route_table_ids" {
  description = "Route table IDs for gateway endpoints"
  type        = list(string)
}

variable "subnet_ids" {
  description = "Private subnet IDs for interface endpoints"
  type        = list(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "gateway_services" {
  description = "AWS service names (short form) to create gateway endpoints for"
  type        = list(string)
  default     = []
}

variable "interface_services" {
  description = "AWS service names (short form) to create interface endpoints for"
  type        = list(string)
  default     = []
}
