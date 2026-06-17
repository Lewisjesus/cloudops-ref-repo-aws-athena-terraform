# Configuración de providers para el ejemplo
# PC-IAC-005: Provider con alias principal y default_tags
# PC-IAC-004: Etiquetas transversales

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

  # PC-IAC-004: Etiquetas transversales aplicadas a todos los recursos
  default_tags {
    tags = {
      Client      = var.client
      Project     = var.project
      Service     = var.service
      Environment = var.environment
      Owner       = "cloudops"
      CostCenter  = "infrastructure"
      ManagedBy   = "terraform"
      Module      = "athena"
    }
  }
}
