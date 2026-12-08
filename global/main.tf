terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = "global"
      ManagedBy   = "Terraform"
    }
  }
}

module "users_setup" {
  source = "../modules/users_setup"

  group_name = "developers"
  # Unused: permissions are currently handled via inline policy in modules/users_setup
  # group_policy_arns = [
  #   "arn:aws:iam::aws:policy/ReadOnlyAccess",
  # ]

  tags = {
    ManagedBy = "terraform"
  }

  users = {
    dmytro = { name = "Dmytro" }
    andrii = { name = "Andrii" }
    bohdan = { name = "Bohdan" }
    anna   = { name = "Anna" }
    vasyl  = { name = "Vasyl" }
  }
}