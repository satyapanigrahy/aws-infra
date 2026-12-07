variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  description = "Name prefix; must match the network stack (it reads /<name>/network/... from Parameter Store)."
  type        = string
  default     = "sandbox"
}

variable "instance_class" {
  description = "Smallest sensible size. About $12 a month while it exists."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage_gb" {
  type    = number
  default = 20
}

variable "engine_version" {
  description = "PostgreSQL major version."
  type        = string
  default     = "16"
}

variable "db_name" {
  type    = string
  default = "employees"
}

variable "final_snapshot" {
  description = "Keep a snapshot when the database is destroyed (a few cents a month, and the leftover check will then list it). Off: sandbox data is disposable."
  type        = bool
  default     = false
}
