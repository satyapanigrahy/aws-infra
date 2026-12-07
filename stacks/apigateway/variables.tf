variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  description = "Name prefix; must match the network and ecs stacks (it reads /<name>/... from Parameter Store)."
  type        = string
  default     = "sandbox"
}

variable "throttle_rate" {
  description = "Requests per second allowed through the API in total (a safety brake while there is no login)."
  type        = number
  default     = 5
}

variable "throttle_burst" {
  description = "Short burst allowed above the rate."
  type        = number
  default     = 10
}
