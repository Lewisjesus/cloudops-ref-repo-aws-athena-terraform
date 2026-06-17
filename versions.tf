# Requisitos de versión de Terraform y providers
# PC-IAC-005: Alias consumidor obligatorio aws.project
# PC-IAC-006: Versiones y estabilidad

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = ">= 4.31.0"
      configuration_aliases = [aws.project]
    }
  }
}
