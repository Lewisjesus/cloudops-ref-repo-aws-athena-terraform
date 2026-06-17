variable "client" {
  description = "Nombre del cliente"
  type        = string
}

variable "project" {
  description = "Nombre del proyecto"
  type        = string
}

variable "service" {
  description = "Nombre del servicio o aplicación"
  type        = string
}

variable "environment" {
  description = "Entorno de despliegue"
  type        = string
}

variable "region" {
  description = "Región AWS"
  type        = string
}

variable "athena_workgroups" {
  description = "Configuración de Athena Workgroups"
  type = map(object({
    description   = optional(string, null)
    state         = optional(string, "ENABLED")
    force_destroy = optional(bool, false)

    configuration = optional(object({
      bytes_scanned_cutoff_per_query     = optional(number, null)
      enforce_workgroup_configuration    = optional(bool, true)
      publish_cloudwatch_metrics_enabled = optional(bool, true)
      requester_pays_enabled             = optional(bool, false)

      engine_version = optional(object({
        selected_engine_version = optional(string, "AUTO")
      }), null)

      result_configuration = optional(object({
        output_location = optional(string, "")

        encryption_configuration = optional(object({
          encryption_option = string
          kms_key_arn       = optional(string, "")
        }), null)
      }), null)
    }), {})

    additional_tags = optional(map(string), {})
  }))

  default = {}
}

variable "athena_databases" {
  description = "Configuración de Athena Databases"
  type = map(object({
    bucket        = optional(string, "")
    comment       = optional(string, null)
    properties    = optional(map(string), {})
    force_destroy = optional(bool, false)

    encryption_configuration = optional(object({
      encryption_option = string
      kms_key           = optional(string, "")
    }), null)
  }))

  default = {}
}

variable "athena_named_queries" {
  description = "Configuración de Athena Named Queries"
  type = map(object({
    database_key = string
    workgroup    = optional(string, null)
    description  = optional(string, null)
    query        = string
  }))

  default = {}
}

variable "athena_data_catalogs" {
  description = "Configuración de Athena Data Catalogs"
  type = map(object({
    description     = string
    type            = string
    parameters      = map(string)
    additional_tags = optional(map(string), {})
  }))

  default = {}
}

variable "athena_prepared_statements" {
  description = "Configuración de Athena Prepared Statements"
  type = map(object({
    workgroup_key   = string
    query_statement = string
    description     = optional(string, null)
  }))

  default = {}
}

variable "athena_capacity_reservations" {
  description = "Configuración de Athena Capacity Reservations"
  type = map(object({
    target_dpus     = number
    additional_tags = optional(map(string), {})
  }))

  default = {}
}
