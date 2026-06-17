# Valores locales y transformaciones del ejemplo
# PC-IAC-009: Lógica de inyección en locals
# PC-IAC-012: Estructuras de datos y reutilización
# PC-IAC-026: Patrón de transformación obligatorio

locals {
  # =============================================================================
  # Prefijo de Gobernanza (PC-IAC-025)
  # =============================================================================
  governance_prefix = "${var.client}-${var.project}-${var.service}-${var.environment}"

  # =============================================================================
  # Output location dinámico para resultados de Athena
  # =============================================================================
  athena_output_location = "s3://${data.aws_s3_bucket.athena_results.id}/athena-results/"

  # =============================================================================
  # KMS ARN por database (resuelto desde data sources)
  # =============================================================================
  database_kms_arns = {
    for key, alias in data.aws_kms_alias.database : key => alias.target_key_arn
  }

  # Primera KMS ARN disponible para usar como fallback en workgroups
  first_kms_arn = length(local.database_kms_arns) > 0 ? values(local.database_kms_arns)[0] : null

  # =============================================================================
  # Transformación de Workgroups (PC-IAC-009, PC-IAC-026)
  # Inyecta IDs dinámicos desde data sources cuando los campos están vacíos
  # =============================================================================
  athena_workgroups_transformed = {
    for key, config in var.athena_workgroups : key => {
      description     = config.description
      state           = config.state
      force_destroy   = try(config.force_destroy, false)
      additional_tags = config.additional_tags

      configuration = config.configuration == null ? null : {
        bytes_scanned_cutoff_per_query     = config.configuration.bytes_scanned_cutoff_per_query
        enforce_workgroup_configuration    = config.configuration.enforce_workgroup_configuration
        publish_cloudwatch_metrics_enabled = config.configuration.publish_cloudwatch_metrics_enabled
        requester_pays_enabled             = config.configuration.requester_pays_enabled
        execution_role                     = try(config.configuration.execution_role, null)
        engine_version                     = config.configuration.engine_version

        result_configuration = config.configuration.result_configuration == null ? null : {
          output_location       = length(try(config.configuration.result_configuration.output_location, "")) > 0 ? config.configuration.result_configuration.output_location : local.athena_output_location
          expected_bucket_owner = try(config.configuration.result_configuration.expected_bucket_owner, null)
          acl_configuration     = try(config.configuration.result_configuration.acl_configuration, null)

          encryption_configuration = config.configuration.result_configuration.encryption_configuration == null ? null : {
            encryption_option = config.configuration.result_configuration.encryption_configuration.encryption_option
            kms_key_arn = (
              contains(["SSE_KMS", "CSE_KMS"], config.configuration.result_configuration.encryption_configuration.encryption_option) &&
              length(try(config.configuration.result_configuration.encryption_configuration.kms_key_arn, "")) == 0
            ) ? local.first_kms_arn : try(config.configuration.result_configuration.encryption_configuration.kms_key_arn, null)
          }
        }

        customer_content_encryption_configuration = try(config.configuration.customer_content_encryption_configuration, null)
        identity_center_configuration             = try(config.configuration.identity_center_configuration, null)
      }
    }
  }

  # =============================================================================
  # Transformación de Databases (PC-IAC-009, PC-IAC-026)
  # Cada database resuelve su propio bucket y KMS desde sus data sources
  # =============================================================================
  athena_databases_transformed = {
    for key, config in var.athena_databases : key => merge(config, {
      # Bucket resuelto desde el data source por database
      bucket = data.aws_s3_bucket.database[key].id

      # KMS key resuelta desde el data source por database
      encryption_configuration = config.encryption_configuration == null ? null : {
        encryption_option = config.encryption_configuration.encryption_option
        kms_key = (
          contains(["SSE_KMS", "CSE_KMS"], config.encryption_configuration.encryption_option) &&
          length(try(config.encryption_configuration.kms_key_alias, "")) > 0
        ) ? local.database_kms_arns[key] : try(config.encryption_configuration.kms_key_alias, null)
      }
    })
  }
}
