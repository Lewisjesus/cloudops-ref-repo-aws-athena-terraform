# Outputs del ejemplo
# PC-IAC-007: Outputs granulares con description

output "athena_workgroups" {
  description = "Información de los Athena Workgroups creados"
  value       = module.athena.athena_workgroups
}

output "athena_workgroup_arns" {
  description = "ARNs de los Athena Workgroups"
  value       = module.athena.athena_workgroup_arns
}

output "athena_workgroup_names" {
  description = "Nombres de los Athena Workgroups"
  value       = module.athena.athena_workgroup_names
}

output "athena_databases" {
  description = "Información de los Athena Databases creados"
  value       = module.athena.athena_databases
}

output "athena_database_names" {
  description = "Nombres de los Athena Databases"
  value       = module.athena.athena_database_names
}

output "athena_named_queries" {
  description = "Named Queries creadas"
  value       = module.athena.athena_named_queries
}

output "athena_data_catalogs" {
  description = "Data Catalogs creados"
  value       = module.athena.athena_data_catalogs
}

output "athena_prepared_statements" {
  description = "Prepared Statements creadas"
  value       = module.athena.athena_prepared_statements
}

output "athena_capacity_reservations" {
  description = "Capacity Reservations creadas"
  value       = module.athena.athena_capacity_reservations
}

# Output útil para ejecutar queries con AWS CLI
output "start_query_examples" {
  description = "Ejemplos de comandos para ejecutar queries en cada workgroup"
  value = {
    for key, name in module.athena.athena_workgroup_names :
    key => "aws athena start-query-execution --query-string '<SQL>' --work-group ${name}"
  }
}
