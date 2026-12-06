variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  description = "Name prefix; must match the network stack (it reads /<name>/network/... from Parameter Store)."
  type        = string
  default     = "sandbox"
}

variable "image_tag" {
  description = "Tag of the employee-service image in the image repository."
  type        = string
  default     = "latest"
}

variable "desired_count" {
  description = "How many copies of employee-service to run. 0 until an image has been pushed to the image repository (then set 1)."
  type        = number
  default     = 0
}

variable "container_port" {
  type    = number
  default = 8080
}

variable "cpu" {
  description = "Fargate CPU units (256 = a quarter of a vCPU, the smallest size)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Fargate memory in MB (512 is the smallest size for 256 CPU)."
  type        = number
  default     = 512
}
