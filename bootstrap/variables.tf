variable "region" {
  description = "AWS region for everything in this repo."
  type        = string
  default     = "ap-south-1"
}

variable "state_bucket_name" {
  description = "Globally unique name for the S3 bucket that holds Terraform state."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository (owner/name) allowed to sign in to AWS from Actions."
  type        = string
  default     = "satyapanigrahy/aws-infra"
}

variable "github_oidc_provider_arn" {
  description = "ARN of an existing GitHub OIDC provider in this account. Leave empty to create one (an account can have only one)."
  type        = string
  default     = ""
}

variable "apply_environment" {
  description = "Name of the GitHub environment (with required reviewers) that may assume the apply role."
  type        = string
  default     = "sandbox"
}

variable "ecr_repository_names" {
  description = "Image repositories to keep in the foundation, so images survive a destroy of the stacks."
  type        = list(string)
  default     = ["employee-service"]
}

variable "budget_email" {
  description = "Email address that receives the budget alerts."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly budget in USD. Alerts at 50% and 100% of actual spend and at 100% forecast."
  type        = number
  default     = 20
}
