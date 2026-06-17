# Valores locales y transformaciones
# PC-IAC-003: Nomenclatura estándar
# PC-IAC-012: Estructuras de datos y reutilización en locals

locals {
  # =============================================================================
  # Prefijo de Gobernanza (PC-IAC-003)
  # =============================================================================
  governance_prefix = "${var.client}-${var.project}-${var.service}-${var.environment}"

  # =============================================================================
  # Construcción de Nombres (PC-IAC-003)
  # =============================================================================
  workgroup_names = {
    for k, v in var.athena_workgroups : k => "${local.governance_prefix}-wkg-${k}"
  }

  database_names = {
    for k, v in var.athena_databases : k => replace("${local.governance_prefix}_db_${k}", "-", "_")
  }

  named_query_names = {
    for k, v in var.athena_named_queries : k => "${local.governance_prefix}-nq-${k}"
  }

  data_catalog_names = {
    for k, v in var.athena_data_catalogs : k => "${local.governance_prefix}-dc-${k}"
  }

  prepared_statement_names = {
    for k, v in var.athena_prepared_statements : k => replace("${local.governance_prefix}_ps_${k}", "-", "_")
  }

  capacity_reservation_names = {
    for k, v in var.athena_capacity_reservations : k => "${local.governance_prefix}-cr-${k}"
  }

  # =============================================================================
  # Resolución de Referencias entre Recursos (PC-IAC-012)
  # Permite que las named queries / prepared statements referencien por clave
  # los workgroups y databases creados en este mismo módulo.
  # =============================================================================

  # Mapa: clave de workgroup -> nombre real del workgroup
  workgroup_name_lookup = {
    for k, v in var.athena_workgroups : k => local.workgroup_names[k]
  }

  # Mapa: clave de database -> nombre real del database
  database_name_lookup = {
    for k, v in var.athena_databases : k => local.database_names[k]
  }

  # Named queries con database/workgroup resueltos
  named_queries_resolved = {
    for k, v in var.athena_named_queries : k => {
      database = lookup(local.database_name_lookup, v.database_key, v.database_key)
      workgroup = v.workgroup != null ? (
        lookup(local.workgroup_name_lookup, v.workgroup, v.workgroup)
      ) : "primary"
      description = v.description
      query       = v.query
    }
  }

  # Prepared statements con workgroup resuelto
  prepared_statements_resolved = {
    for k, v in var.athena_prepared_statements : k => {
      workgroup_name  = lookup(local.workgroup_name_lookup, v.workgroup_key, v.workgroup_key)
      query_statement = v.query_statement
      description     = v.description
    }
  }
}
