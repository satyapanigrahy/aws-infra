terraform {
  required_version = ">= 1.11"

  # Bucket, key and region are passed by the workflow (-backend-config), so this
  # code has no account-specific values in it.
  backend "s3" {
    use_lockfile = true
    encrypt      = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.81"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project    = "aws-infra"
      managed-by = "terraform"
      layer      = "stack"
      stack      = "apigateway"
    }
  }
}
