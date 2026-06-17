# Variables de entrada del módulo
# PC-IAC-002: Variables obligatorias y buenas prácticas
# PC-IAC-009: Tipos de datos y lógica
# PC-IAC-016: Manejo de secretos
# PC-IAC-023: Roles/SG/VPC/Buckets/KMS deben ser variables de entrada

# =============================================================================
# Variables de Gobernanza (PC-IAC-002, PC-IAC-003)
# =============================================================================

variable "client" {
  description = "Nombre del cliente asociado a los recursos de Athena"
  type        = string

  validation {
    condition     = length(var.client) > 0 && length(var.client) <= 10
    error_message = "El valor de client no puede estar vacío y debe tener máximo 10 caracteres."
  }
}

variable "project" {
  description = "Nombre del proyecto asociado a los recursos de Athena"
  type        = string

  validation {
    condition     = length(var.project) > 0 && length(var.project) <= 15
    error_message = "El valor de project no puede estar vacío y debe tener máximo 15 caracteres."
  }
}

variable "service" {
  description = "Nombre del servicio o aplicación asociado a los recursos de Athena"
  type        = string

  validation {
    condition     = length(var.service) > 0 && length(var.service) <= 15
    error_message = "El valor de service no puede estar vacío y debe tener máximo 15 caracteres."
  }
}

variable "environment" {
  description = "Entorno en el que se desplegarán los recursos de Athena (dev, qa, pdn, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "qa", "pdn", "prod"], var.environment)
    error_message = "El entorno debe ser uno de: dev, qa, pdn, prod."
  }
}

variable "region" {
  description = "AWS region para los recursos de Athena"
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.region))
    error_message = "La región debe tener un formato válido (ej: us-east-1, eu-west-1)."
  }
}

# =============================================================================
# Variable Principal: Athena Workgroups (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_workgroups" {
  description = "Configuración de Athena Workgroups. El bucket de resultados y las KMS Keys deben ser inyectados desde el dominio correspondiente (PC-IAC-023)."
  type = map(object({
    # Configuración básica del Workgroup
    description   = optional(string, null)
    state         = optional(string, "ENABLED")
    force_destroy = optional(bool, false)

    # Configuración del Workgroup
    configuration = optional(object({
      bytes_scanned_cutoff_per_query     = optional(string, null)
      enforce_workgroup_configuration    = optional(bool, true)
      publish_cloudwatch_metrics_enabled = optional(bool, true)
      requester_pays_enabled             = optional(bool, false)
      execution_role                     = optional(string, null)

      # Engine version configuration
      engine_version = optional(object({
        selected_engine_version = optional(string, "AUTO")
      }), null)

      # Result configuration
      result_configuration = optional(object({
        output_location       = optional(string, null)
        expected_bucket_owner = optional(string, null)

        # Configuración de cifrado (PC-IAC-020: hardenizado)
        encryption_configuration = optional(object({
          encryption_option = string # SSE_S3, SSE_KMS, CSE_KMS
          kms_key_arn       = optional(string, null)
        }), null)

        # Configuración de ACL
        acl_configuration = optional(object({
          s3_acl_option = string # BUCKET_OWNER_FULL_CONTROL
        }), null)
      }), null)

      # Customer Content Encryption Configuration
      customer_content_encryption_configuration = optional(object({
        kms_key = string
      }), null)

      # Identity Center Configuration
      identity_center_configuration = optional(object({
        enable_identity_center  = optional(bool, false)
        identity_center_instance_arn = optional(string, null)
      }), null)
    }), {})

    # Etiquetas adicionales específicas para este Workgroup
    additional_tags = optional(map(string), {})
  }))

  default = {}

  # Validación: state debe ser ENABLED o DISABLED
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      contains(["ENABLED", "DISABLED"], v.state)
    ])
    error_message = "state debe ser ENABLED o DISABLED."
  }

  # Validación: encryption_option válido
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      try(v.configuration.result_configuration.encryption_configuration, null) == null ||
      contains(["SSE_S3", "SSE_KMS", "CSE_KMS"], try(v.configuration.result_configuration.encryption_configuration.encryption_option, ""))
    ])
    error_message = "encryption_option debe ser uno de: SSE_S3, SSE_KMS, CSE_KMS."
  }

  # Validación: si encryption_option es SSE_KMS o CSE_KMS, kms_key_arn es obligatorio
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      try(v.configuration.result_configuration.encryption_configuration, null) == null ||
      !contains(["SSE_KMS", "CSE_KMS"], try(v.configuration.result_configuration.encryption_configuration.encryption_option, "")) ||
      try(length(v.configuration.result_configuration.encryption_configuration.kms_key_arn) > 0, false)
    ])
    error_message = "Si encryption_option es SSE_KMS o CSE_KMS, kms_key_arn es obligatorio."
  }

  # Validación: selected_engine_version válido
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      try(v.configuration.engine_version, null) == null ||
      contains(["AUTO", "Athena engine version 2", "Athena engine version 3", "PySpark engine version 3"], try(v.configuration.engine_version.selected_engine_version, "AUTO"))
    ])
    error_message = "selected_engine_version debe ser AUTO, Athena engine version 2, Athena engine version 3, o PySpark engine version 3."
  }

  # Validación: ARN de execution_role si se especifica
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      try(v.configuration.execution_role, null) == null ||
      can(regex("^arn:aws:iam::\\d{12}:role/.+$", try(v.configuration.execution_role, "")))
    ])
    error_message = "execution_role debe ser un ARN válido de IAM role si se especifica."
  }

  # Validación: s3_acl_option válido
  validation {
    condition = alltrue([
      for k, v in var.athena_workgroups :
      try(v.configuration.result_configuration.acl_configuration, null) == null ||
      try(v.configuration.result_configuration.acl_configuration.s3_acl_option, "") == "BUCKET_OWNER_FULL_CONTROL"
    ])
    error_message = "s3_acl_option solo soporta el valor BUCKET_OWNER_FULL_CONTROL."
  }
}

# =============================================================================
# Variable: Athena Databases (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_databases" {
  description = "Configuración de Athena Databases. Los buckets S3 deben ser inyectados desde el dominio de Datos (PC-IAC-023)."
  type = map(object({
    bucket        = string
    comment       = optional(string, null)
    properties    = optional(map(string), {})
    force_destroy = optional(bool, false)

    # Configuración de cifrado (PC-IAC-020)
    encryption_configuration = optional(object({
      encryption_option = string # SSE_S3, SSE_KMS, CSE_KMS
      kms_key           = optional(string, null)
    }), null)

    # Configuración de ACL
    acl_configuration = optional(object({
      s3_acl_option = string # BUCKET_OWNER_FULL_CONTROL
    }), null)

    expected_bucket_owner = optional(string, null)
  }))

  default = {}

  # Validación: nombre de database (solo minúsculas, números y guiones bajos)
  validation {
    condition = alltrue([
      for k, v in var.athena_databases :
      can(regex("^[a-z0-9_]+$", k))
    ])
    error_message = "Las claves de athena_databases deben contener solo minúsculas, números y guiones bajos (requisito de Athena)."
  }

  # Validación: encryption_option válido
  validation {
    condition = alltrue([
      for k, v in var.athena_databases :
      v.encryption_configuration == null ||
      contains(["SSE_S3", "SSE_KMS", "CSE_KMS"], try(v.encryption_configuration.encryption_option, ""))
    ])
    error_message = "encryption_option debe ser uno de: SSE_S3, SSE_KMS, CSE_KMS."
  }

  # Validación: kms_key obligatorio para SSE_KMS / CSE_KMS
  validation {
    condition = alltrue([
      for k, v in var.athena_databases :
      v.encryption_configuration == null ||
      !contains(["SSE_KMS", "CSE_KMS"], try(v.encryption_configuration.encryption_option, "")) ||
      try(length(v.encryption_configuration.kms_key) > 0, false)
    ])
    error_message = "Si encryption_option es SSE_KMS o CSE_KMS, kms_key es obligatorio."
  }
}

# =============================================================================
# Variable: Athena Named Queries (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_named_queries" {
  description = "Configuración de Athena Named Queries (queries guardadas reutilizables)."
  type = map(object({
    database_key = string # Clave del database en var.athena_databases (o nombre directo)
    workgroup    = optional(string, null) # Nombre del workgroup; si null usa el primary
    description  = optional(string, null)
    query        = string
  }))

  default = {}

  # Validación: query no vacío
  validation {
    condition = alltrue([
      for k, v in var.athena_named_queries :
      length(v.query) > 0
    ])
    error_message = "El campo query no puede estar vacío en las named queries."
  }
}

# =============================================================================
# Variable: Athena Data Catalogs (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_data_catalogs" {
  description = "Configuración de Athena Data Catalogs (federación de metadatos: Glue, Hive, Lambda)."
  type = map(object({
    description = string
    type        = string # LAMBDA, GLUE, HIVE, FEDERATED
    parameters  = map(string)

    # Etiquetas adicionales específicas para este Data Catalog
    additional_tags = optional(map(string), {})
  }))

  default = {}

  # Validación: type válido
  validation {
    condition = alltrue([
      for k, v in var.athena_data_catalogs :
      contains(["LAMBDA", "GLUE", "HIVE", "FEDERATED"], v.type)
    ])
    error_message = "type debe ser uno de: LAMBDA, GLUE, HIVE, FEDERATED."
  }

  # Validación: description longitud
  validation {
    condition = alltrue([
      for k, v in var.athena_data_catalogs :
      length(v.description) > 0 && length(v.description) <= 256
    ])
    error_message = "description del data catalog no puede estar vacío y debe tener máximo 256 caracteres."
  }
}

# =============================================================================
# Variable: Athena Prepared Statements (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_prepared_statements" {
  description = "Configuración de Athena Prepared Statements (queries parametrizadas)."
  type = map(object({
    workgroup_key   = string # Clave del workgroup en var.athena_workgroups (o nombre directo)
    query_statement = string
    description     = optional(string, null)
  }))

  default = {}

  # Validación: query_statement no vacío
  validation {
    condition = alltrue([
      for k, v in var.athena_prepared_statements :
      length(v.query_statement) > 0
    ])
    error_message = "query_statement no puede estar vacío."
  }
}

# =============================================================================
# Variable: Athena Capacity Reservations (PC-IAC-002, PC-IAC-009)
# =============================================================================

variable "athena_capacity_reservations" {
  description = "Configuración de Athena Capacity Reservations para queries con capacidad provisionada."
  type = map(object({
    target_dpus = number

    # Etiquetas adicionales específicas para esta Capacity Reservation
    additional_tags = optional(map(string), {})
  }))

  default = {}

  # Validación: target_dpus mínimo de 24 (requisito de AWS)
  validation {
    condition = alltrue([
      for k, v in var.athena_capacity_reservations :
      v.target_dpus >= 24
    ])
    error_message = "target_dpus debe ser >= 24 (mínimo requerido por AWS Athena)."
  }
}
