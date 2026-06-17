# Data sources del ejemplo
# PC-IAC-011: Data Sources para obtener IDs dinámicos
# PC-IAC-017: Comunicación entre dominios mediante Data Sources

locals {
  # Fallback para bucket de resultados de Athena
  s3_bucket_athena_results = length(var.s3_bucket_athena_results) > 0 ? var.s3_bucket_athena_results : "${var.client}-${var.project}-${var.environment}-s3-athena-results"

  # Extraer nombres únicos de buckets y KMS aliases de las databases
  database_bucket_names = {
    for key, config in var.athena_databases : key => config.bucket_name
  }

  database_kms_aliases = {
    for key, config in var.athena_databases : key => try(config.encryption_configuration.kms_key_alias, "")
    if config.encryption_configuration != null && length(try(config.encryption_configuration.kms_key_alias, "")) > 0
  }
}

# =============================================================================
# Bucket S3 para resultados de Athena (global para workgroups)
# =============================================================================

data "aws_s3_bucket" "athena_results" {
  provider = aws.principal
  bucket   = local.s3_bucket_athena_results
}

# =============================================================================
# Buckets S3 por Database (Dominio Datos)
# =============================================================================

data "aws_s3_bucket" "database" {
  provider = aws.principal
  for_each = local.database_bucket_names
  bucket   = each.value
}

# =============================================================================
# KMS Keys por Database (Dominio Seguridad)
# =============================================================================

data "aws_kms_alias" "database" {
  provider = aws.principal
  for_each = local.database_kms_aliases
  name     = each.value
}

# =============================================================================
# Identidad y región actual
# =============================================================================

data "aws_region" "current" {
  provider = aws.principal
}

data "aws_caller_identity" "current" {
  provider = aws.principal
}
