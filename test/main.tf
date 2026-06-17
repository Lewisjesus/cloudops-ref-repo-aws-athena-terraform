# Bucket S3 temporal para la prueba (no existe previamente en la cuenta)
resource "aws_s3_bucket" "test_athena" {
  provider      = aws.principal
  bucket        = "${var.client}-${var.project}-${var.service}-${var.environment}-s3-athena-test-${random_id.suffix.hex}"
  force_destroy = true
}

resource "random_id" "suffix" {
  byte_length = 4
}

# Transformación local: inyectar bucket dinámico donde el tfvars dejó vacío
locals {
  athena_workgroups_transformed = {
    for key, config in var.athena_workgroups : key => merge(config, {
      configuration = config.configuration == null ? null : merge(config.configuration, {
        result_configuration = config.configuration.result_configuration == null ? null : merge(config.configuration.result_configuration, {
          output_location = length(try(config.configuration.result_configuration.output_location, "")) > 0 ? config.configuration.result_configuration.output_location : "s3://${aws_s3_bucket.test_athena.id}/results/"
        })
      })
    })
  }

  athena_databases_transformed = {
    for key, config in var.athena_databases : key => merge(config, {
      bucket = length(config.bucket) > 0 ? config.bucket : aws_s3_bucket.test_athena.id
    })
  }
}

# Invocación del módulo
module "athena" {
  source = "../"

  providers = {
    aws.project = aws.principal
  }

  client      = var.client
  project     = var.project
  service     = var.service
  environment = var.environment
  region      = var.region

  athena_workgroups            = local.athena_workgroups_transformed
  athena_databases             = local.athena_databases_transformed
  athena_named_queries         = var.athena_named_queries
  athena_data_catalogs         = var.athena_data_catalogs
  athena_prepared_statements   = var.athena_prepared_statements
  athena_capacity_reservations = var.athena_capacity_reservations
}
