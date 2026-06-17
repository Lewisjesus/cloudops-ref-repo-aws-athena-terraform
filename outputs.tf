# Outputs del módulo
# PC-IAC-007: Outputs granulares con description obligatorio
# PC-IAC-014: Splat Expressions para extracción limpia

# =============================================================================
# Athena Workgroup Outputs
# =============================================================================

output "athena_workgroups" {
  description = "Información de los Athena Workgroups creados"
  value = {
    for k, v in aws_athena_workgroup.this : k => {
      id            = v.id
      arn           = v.arn
      name          = v.name
      description   = v.description
      state         = v.state
      configuration = v.configuration
    }
  }
}

output "athena_workgroup_arns" {
  description = "Mapa de ARNs de los Athena Workgroups"
  value = {
    for k, v in aws_athena_workgroup.this : k => v.arn
  }
}

output "athena_workgroup_names" {
  description = "Mapa de nombres de los Athena Workgroups"
  value = {
    for k, v in aws_athena_workgroup.this : k => v.name
  }
}

# =============================================================================
# Athena Database Outputs
# =============================================================================

output "athena_databases" {
  description = "Información de los Athena Databases creados"
  value = {
    for k, v in aws_athena_database.this : k => {
      id     = v.id
      name   = v.name
      bucket = v.bucket
    }
  }
}

output "athena_database_names" {
  description = "Mapa de nombres de los Athena Databases"
  value = {
    for k, v in aws_athena_database.this : k => v.name
  }
}

# =============================================================================
# Athena Named Query Outputs
# =============================================================================

output "athena_named_queries" {
  description = "Información de las Athena Named Queries creadas"
  value = {
    for k, v in aws_athena_named_query.this : k => {
      id        = v.id
      name      = v.name
      database  = v.database
      workgroup = v.workgroup
    }
  }
}

output "athena_named_query_ids" {
  description = "Mapa de IDs de las Athena Named Queries"
  value = {
    for k, v in aws_athena_named_query.this : k => v.id
  }
}

# =============================================================================
# Athena Data Catalog Outputs
# =============================================================================

output "athena_data_catalogs" {
  description = "Información de los Athena Data Catalogs creados"
  value = {
    for k, v in aws_athena_data_catalog.this : k => {
      id          = v.id
      arn         = v.arn
      name        = v.name
      type        = v.type
      description = v.description
    }
  }
}

output "athena_data_catalog_arns" {
  description = "Mapa de ARNs de los Athena Data Catalogs"
  value = {
    for k, v in aws_athena_data_catalog.this : k => v.arn
  }
}

# =============================================================================
# Athena Prepared Statement Outputs
# =============================================================================

output "athena_prepared_statements" {
  description = "Información de los Athena Prepared Statements creados"
  value = {
    for k, v in aws_athena_prepared_statement.this : k => {
      id        = v.id
      name      = v.name
      workgroup = v.workgroup
    }
  }
}

# =============================================================================
# Athena Capacity Reservation Outputs
# =============================================================================

output "athena_capacity_reservations" {
  description = "Información de las Athena Capacity Reservations creadas"
  value = {
    for k, v in aws_athena_capacity_reservation.this : k => {
      arn         = v.arn
      name        = v.name
      target_dpus = v.target_dpus
      status      = v.status
    }
  }
}

output "athena_capacity_reservation_arns" {
  description = "Mapa de ARNs de las Athena Capacity Reservations"
  value = {
    for k, v in aws_athena_capacity_reservation.this : k => v.arn
  }
}

# =============================================================================
# Outputs Agregados (PC-IAC-014: Splat Expressions)
# =============================================================================

output "all_workgroup_arns" {
  description = "Lista de todos los ARNs de Athena Workgroups creados"
  value       = values(aws_athena_workgroup.this)[*].arn
}

output "all_workgroup_names" {
  description = "Lista de todos los nombres de Athena Workgroups creados"
  value       = values(aws_athena_workgroup.this)[*].name
}

output "all_database_names" {
  description = "Lista de todos los nombres de Athena Databases creados"
  value       = values(aws_athena_database.this)[*].name
}

output "all_data_catalog_arns" {
  description = "Lista de todos los ARNs de Athena Data Catalogs creados"
  value       = values(aws_athena_data_catalog.this)[*].arn
}
