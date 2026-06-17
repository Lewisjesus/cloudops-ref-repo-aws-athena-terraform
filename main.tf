# Recursos principales del módulo
# PC-IAC-003: Nomenclatura estándar
# PC-IAC-004: Etiquetas obligatorias
# PC-IAC-005: Provider aws.project
# PC-IAC-010: for_each obligatorio
# PC-IAC-014: Bloques dinámicos
# PC-IAC-020: Hardenizado de seguridad
# PC-IAC-023: Responsabilidad única - Solo recursos de Athena

# =============================================================================
# Athena Workgroup (PC-IAC-010, PC-IAC-014)
# =============================================================================
resource "aws_athena_workgroup" "this" {
  provider = aws.project
  for_each = var.athena_workgroups

  name          = local.workgroup_names[each.key]
  description   = each.value.description
  state         = each.value.state
  force_destroy = each.value.force_destroy

  # Configuración del Workgroup (PC-IAC-014)
  dynamic "configuration" {
    for_each = each.value.configuration != null ? [each.value.configuration] : []

    content {
      bytes_scanned_cutoff_per_query     = configuration.value.bytes_scanned_cutoff_per_query
      enforce_workgroup_configuration    = configuration.value.enforce_workgroup_configuration
      publish_cloudwatch_metrics_enabled = configuration.value.publish_cloudwatch_metrics_enabled
      requester_pays_enabled             = configuration.value.requester_pays_enabled
      execution_role                     = configuration.value.execution_role

      # Engine version
      dynamic "engine_version" {
        for_each = configuration.value.engine_version != null ? [configuration.value.engine_version] : []

        content {
          selected_engine_version = engine_version.value.selected_engine_version
        }
      }

      # Result configuration
      dynamic "result_configuration" {
        for_each = configuration.value.result_configuration != null ? [configuration.value.result_configuration] : []

        content {
          output_location       = result_configuration.value.output_location
          expected_bucket_owner = result_configuration.value.expected_bucket_owner

          # Encryption configuration (PC-IAC-020)
          dynamic "encryption_configuration" {
            for_each = result_configuration.value.encryption_configuration != null ? [result_configuration.value.encryption_configuration] : []

            content {
              encryption_option = encryption_configuration.value.encryption_option
              kms_key_arn       = encryption_configuration.value.kms_key_arn
            }
          }

          # ACL configuration
          dynamic "acl_configuration" {
            for_each = result_configuration.value.acl_configuration != null ? [result_configuration.value.acl_configuration] : []

            content {
              s3_acl_option = acl_configuration.value.s3_acl_option
            }
          }
        }
      }

      # Customer Content Encryption Configuration (PC-IAC-020)
      dynamic "customer_content_encryption_configuration" {
        for_each = configuration.value.customer_content_encryption_configuration != null ? [configuration.value.customer_content_encryption_configuration] : []

        content {
          kms_key = customer_content_encryption_configuration.value.kms_key
        }
      }

      # Identity Center Configuration
      dynamic "identity_center_configuration" {
        for_each = configuration.value.identity_center_configuration != null ? [configuration.value.identity_center_configuration] : []

        content {
          enable_identity_center       = identity_center_configuration.value.enable_identity_center
          identity_center_instance_arn = identity_center_configuration.value.identity_center_instance_arn
        }
      }
    }
  }

  # Etiquetas (PC-IAC-004)
  tags = merge(
    {
      Name = local.workgroup_names[each.key]
    },
    each.value.additional_tags
  )
}

# =============================================================================
# Athena Database (PC-IAC-010, PC-IAC-014, PC-IAC-020)
# =============================================================================
resource "aws_athena_database" "this" {
  provider = aws.project
  for_each = var.athena_databases

  name                  = local.database_names[each.key]
  bucket                = each.value.bucket
  comment               = each.value.comment
  properties            = length(each.value.properties) > 0 ? each.value.properties : null
  force_destroy         = each.value.force_destroy
  expected_bucket_owner = each.value.expected_bucket_owner

  # Encryption configuration (PC-IAC-020)
  dynamic "encryption_configuration" {
    for_each = each.value.encryption_configuration != null ? [each.value.encryption_configuration] : []

    content {
      encryption_option = encryption_configuration.value.encryption_option
      kms_key           = encryption_configuration.value.kms_key
    }
  }

  # ACL configuration
  dynamic "acl_configuration" {
    for_each = each.value.acl_configuration != null ? [each.value.acl_configuration] : []

    content {
      s3_acl_option = acl_configuration.value.s3_acl_option
    }
  }
}

# =============================================================================
# Athena Named Queries (PC-IAC-010)
# =============================================================================
resource "aws_athena_named_query" "this" {
  provider = aws.project
  for_each = local.named_queries_resolved

  name        = local.named_query_names[each.key]
  database    = each.value.database
  workgroup   = each.value.workgroup
  description = each.value.description
  query       = each.value.query

  # Asegurar que el workgroup y database existan antes de crear la query
  depends_on = [
    aws_athena_workgroup.this,
    aws_athena_database.this,
  ]
}

# =============================================================================
# Athena Data Catalog (PC-IAC-010)
# =============================================================================
resource "aws_athena_data_catalog" "this" {
  provider = aws.project
  for_each = var.athena_data_catalogs

  name        = local.data_catalog_names[each.key]
  description = each.value.description
  type        = each.value.type
  parameters  = each.value.parameters

  # Etiquetas (PC-IAC-004)
  tags = merge(
    {
      Name = local.data_catalog_names[each.key]
    },
    each.value.additional_tags
  )
}

# =============================================================================
# Athena Prepared Statement (PC-IAC-010)
# =============================================================================
resource "aws_athena_prepared_statement" "this" {
  provider = aws.project
  for_each = local.prepared_statements_resolved

  name            = local.prepared_statement_names[each.key]
  workgroup       = each.value.workgroup_name
  query_statement = each.value.query_statement
  description     = each.value.description

  depends_on = [
    aws_athena_workgroup.this,
  ]
}

# =============================================================================
# Athena Capacity Reservation (PC-IAC-010)
# =============================================================================
resource "aws_athena_capacity_reservation" "this" {
  provider = aws.project
  for_each = var.athena_capacity_reservations

  name        = local.capacity_reservation_names[each.key]
  target_dpus = each.value.target_dpus

  # Etiquetas (PC-IAC-004)
  tags = merge(
    {
      Name = local.capacity_reservation_names[each.key]
    },
    each.value.additional_tags
  )
}
