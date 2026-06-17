terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.31.0"
    }
  }
}

provider "aws" {
  region  = var.region
  profile = "kappa_lab"
  alias   = "principal"

  default_tags {
    tags = {
      Client      = var.client
      Project     = var.project
      Service     = var.service
      Environment = var.environment
      ManagedBy   = "terraform"
      Module      = "athena"
    }
  }
}
