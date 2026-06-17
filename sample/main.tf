# Invocación del módulo padre
# PC-IAC-013: Estructura de llamada a módulos
# PC-IAC-021: Configuración desde locals
# PC-IAC-026: Consumir local.* transformado

############################################################################
# Invocación del Módulo Padre (Athena)
############################################################################
module "athena" {
  source = "../" # Apunta al directorio padre (el módulo de referencia)

  # B. Providers (PC-IAC-005)
  providers = {
    aws.project = aws.principal
  }

  # C. Variables de Gobernanza (PC-IAC-003)
  client      = var.client
  project     = var.project
  service     = var.service
  environment = var.environment
  region      = var.region

  # E. Variables de Configuración (PC-IAC-026)
  # Consumir configuración transformada desde locals
  athena_workgroups            = local.athena_workgroups_transformed
  athena_databases             = local.athena_databases_transformed
  athena_named_queries         = var.athena_named_queries
  athena_data_catalogs         = var.athena_data_catalogs
  athena_prepared_statements   = var.athena_prepared_statements
  athena_capacity_reservations = var.athena_capacity_reservations
}
