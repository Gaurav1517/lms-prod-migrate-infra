terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.28.0"
    }
  }
}

#########################
# Provider
#########################
provider "aws" {
  region  = var.aws_region
  profile = var.profile_name
}