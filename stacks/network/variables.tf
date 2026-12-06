variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  description = "Name prefix for everything in this stack, and the Parameter Store path (/<name>/network/...)."
  type        = string
  default     = "sandbox"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones (one public and one private subnet each)."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3."
  }
}

variable "enable_nat" {
  description = "Create one NAT gateway (about $32 a month while it exists) so private subnets can reach the internet. Off by default: tasks run in public subnets and the database needs no internet."
  type        = bool
  default     = false
}
