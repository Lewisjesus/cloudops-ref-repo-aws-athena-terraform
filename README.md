# Módulo de Referencia: Amazon Athena

Módulo de Terraform para crear recursos de Amazon Athena de forma reutilizable: Workgroups, Databases, Named Queries, Data Catalogs, Prepared Statements y Capacity Reservations. Sigue el principio de responsabilidad única (PC-IAC-023).

## Descripción

Este módulo crea exclusivamente recursos del dominio Athena, dejando los buckets S3, KMS Keys e IAM Roles como variables de entrada (a inyectar desde sus dominios correspondientes). Es útil para:

- Crear Workgroups con políticas de cifrado y límites por query
- Definir Databases lógicas sobre buckets S3 existentes
- Versionar Named Queries (queries reutilizables)
- Federar fuentes de datos vía Data Catalogs (Glue, Hive, Lambda, FEDERATED)
- Versionar Prepared Statements (queries parametrizadas)
- Reservar capacidad provisionada (DPUs) para queries de alto volumen

## Uso

```hcl
module "athena" {
  source = "git::https://github.com/somospragma/cloudops-ref-repo-aws-athena-terraform.git?ref=v1.0.0"

  providers = {
    aws.project = aws.principal
  }

  client      = var.client
  project     = var.project
  service     = var.service
  environment = var.environment
  region      = var.region

  athena_workgroups            = local.athena_workgroups_config
  athena_databases             = local.athena_databases_config
  athena_named_queries         = local.athena_named_queries_config
  athena_data_catalogs         = local.athena_data_catalogs_config
  athena_prepared_statements   = local.athena_prepared_statements_config
  athena_capacity_reservations = local.athena_capacity_reservations_config
}
```

## Inputs

| Nombre | Descripción | Tipo | Requerido |
|--------|-------------|------|-----------|
| `client` | Nombre del cliente (máx 10 caracteres) | `string` | Sí |
| `project` | Nombre del proyecto (máx 15 caracteres) | `string` | Sí |
| `service` | Nombre del servicio o aplicación (máx 15 caracteres) | `string` | Sí |
| `environment` | Entorno: dev, qa, pdn, prod | `string` | Sí |
| `region` | Región AWS | `string` | Sí |
| `athena_workgroups` | Mapa de configuración de Workgroups | `map(object)` | No |
| `athena_databases` | Mapa de configuración de Databases | `map(object)` | No |
| `athena_named_queries` | Mapa de configuración de Named Queries | `map(object)` | No |
| `athena_data_catalogs` | Mapa de configuración de Data Catalogs | `map(object)` | No |
| `athena_prepared_statements` | Mapa de configuración de Prepared Statements | `map(object)` | No |
| `athena_capacity_reservations` | Mapa de configuración de Capacity Reservations | `map(object)` | No |

### Estructura de `athena_workgroups`

```hcl
athena_workgroups = {
  "analytics" = {
    description   = "Workgroup para analítica de negocio"
    state         = "ENABLED"
    force_destroy = false

    configuration = {
      bytes_scanned_cutoff_per_query     = "10737418240" # 10 GB (string para evitar pérdida de precisión)
      enforce_workgroup_configuration    = true
      publish_cloudwatch_metrics_enabled = true
      requester_pays_enabled             = false

      engine_version = {
        selected_engine_version = "Athena engine version 3"
      }

      result_configuration = {
        output_location = "s3://my-bucket/athena-results/"

        encryption_configuration = {
          encryption_option = "SSE_KMS"
          kms_key_arn       = "arn:aws:kms:us-east-1:123456789012:key/abc-123"
        }

        acl_configuration = {
          s3_acl_option = "BUCKET_OWNER_FULL_CONTROL"
        }
      }
    }

    additional_tags = {
      Workload = "bi-reports"
    }
  }

  "datascience" = {
    description   = "Workgroup para queries exploratorias de Data Science"
    state         = "ENABLED"
    force_destroy = false

    configuration = {
      enforce_workgroup_configuration    = false
      publish_cloudwatch_metrics_enabled = true
      requester_pays_enabled             = false
      execution_role                     = "arn:aws:iam::123456789012:role/athena-pyspark-role"

      engine_version = {
        selected_engine_version = "PySpark engine version 3"
      }

      result_configuration = {
        output_location = "s3://my-bucket/athena-results/"

        encryption_configuration = {
          encryption_option = "SSE_S3"
        }
      }
    }

    additional_tags = {
      Workload = "data-science"
    }
  }
}
```

> **Nota:** `bytes_scanned_cutoff_per_query` se define como `string` para evitar que Terraform convierta valores grandes (> 2^32) a notación científica float, lo cual es rechazado por el provider AWS. El módulo convierte internamente el valor a entero.

### Estructura de `athena_databases`

```hcl
athena_databases = {
  "ventas" = {
    bucket        = "my-data-lake-bucket"
    comment       = "Database de ventas"
    force_destroy = true

    properties = {
      "creator" = "data-engineering"
    }

    encryption_configuration = {
      encryption_option = "SSE_KMS"
      kms_key           = "arn:aws:kms:us-east-1:123456789012:key/abc-123"
    }
  }
}
```

### Estructura de `athena_named_queries`

```hcl
athena_named_queries = {
  "top_clientes" = {
    database_key = "ventas"      # referencia a athena_databases
    workgroup    = "analytics"   # referencia a athena_workgroups (o null para 'primary')
    description  = "Top 10 clientes del último mes"
    query        = "SELECT cliente_id, SUM(total) AS total FROM ventas GROUP BY cliente_id ORDER BY total DESC LIMIT 10"
  }

  "ventas_por_region" = {
    database_key = "ventas"
    workgroup    = "analytics"
    description  = "Resumen de ventas agrupadas por región"
    query        = "SELECT region, SUM(total) AS total FROM ventas GROUP BY region ORDER BY total DESC"
  }
}
```

### Estructura de `athena_data_catalogs`

```hcl
athena_data_catalogs = {
  "glue_catalog" = {
    description = "Catálogo Glue compartido"
    type        = "GLUE"
    parameters = {
      "catalog-id" = "123456789012"
    }
  }

  "lambda_catalog" = {
    description = "Catálogo federado vía Lambda"
    type        = "LAMBDA"
    parameters = {
      "metadata-function" = "arn:aws:lambda:us-east-1:123456789012:function:metadata"
      "record-function"   = "arn:aws:lambda:us-east-1:123456789012:function:record"
    }
  }
}
```

### Estructura de `athena_prepared_statements`

```hcl
athena_prepared_statements = {
  "ventas_por_fecha" = {
    workgroup_key   = "analytics"
    description     = "Consulta ventas por rango de fechas"
    query_statement = "SELECT * FROM ventas WHERE fecha BETWEEN ? AND ?"
  }
}
```

### Estructura de `athena_capacity_reservations`

```hcl
athena_capacity_reservations = {
  "batch_processing" = {
    target_dpus = 24
  }
}
```

## Outputs

| Nombre | Descripción |
|--------|-------------|
| `athena_workgroups` | Información completa de los Workgroups creados |
| `athena_workgroup_arns` | Mapa de ARNs de Workgroups |
| `athena_workgroup_names` | Mapa de nombres de Workgroups |
| `athena_databases` | Información completa de los Databases creados |
| `athena_database_names` | Mapa de nombres de Databases |
| `athena_named_queries` | Información completa de las Named Queries creadas |
| `athena_named_query_ids` | Mapa de IDs de Named Queries |
| `athena_data_catalogs` | Información completa de los Data Catalogs creados |
| `athena_data_catalog_arns` | Mapa de ARNs de Data Catalogs |
| `athena_prepared_statements` | Información completa de los Prepared Statements creados |
| `athena_capacity_reservations` | Información completa de las Capacity Reservations creadas |
| `athena_capacity_reservation_arns` | Mapa de ARNs de Capacity Reservations |
| `all_workgroup_arns` | Lista de todos los ARNs de Workgroups |
| `all_workgroup_names` | Lista de todos los nombres de Workgroups |
| `all_database_names` | Lista de todos los nombres de Databases |
| `all_data_catalog_arns` | Lista de todos los ARNs de Data Catalogs |

## Requisitos

| Nombre | Versión |
|--------|---------|
| terraform | >= 1.0.0 |
| aws | >= 4.31.0 |

## Providers

| Nombre | Alias |
|--------|-------|
| aws | aws.project |

## Cumplimiento PC-IAC

Este módulo cumple con las siguientes reglas de gobernanza:

| Regla | Descripción | Implementación |
|-------|-------------|----------------|
| PC-IAC-001 | Estructura de Módulo | 10 archivos raíz + 8 en sample/ |
| PC-IAC-002 | Variables | `map(object)` con validaciones |
| PC-IAC-003 | Nomenclatura | `{client}-{project}-{service}-{environment}-<tipo>-{key}` |
| PC-IAC-004 | Etiquetas | `Name` explícito + `additional_tags` |
| PC-IAC-005 | Providers | Alias `aws.project` obligatorio |
| PC-IAC-006 | Versiones | `required_version >= 1.0.0` |
| PC-IAC-007 | Outputs | Granulares con `description` |
| PC-IAC-010 | for_each | Obligatorio para todos los recursos |
| PC-IAC-014 | Bloques Dinámicos | Para configuration, encryption, ACL, etc. |
| PC-IAC-016 | Manejo de secretos | KMS para cifrado de resultados |
| PC-IAC-020 | Hardenizado | Encryption configurable en workgroup y database |
| PC-IAC-023 | Responsabilidad Única | Solo recursos del dominio Athena |

## Decisiones de Diseño

### Solo Recursos del Dominio Athena

Este módulo solo crea recursos de Athena (Workgroups, Databases, Named Queries, Data Catalogs, Prepared Statements, Capacity Reservations). Los recursos transversales se inyectan:

- **Buckets S3** para resultados y datos: variable `bucket` / `output_location`
- **KMS Keys** para cifrado: variable `kms_key_arn` / `kms_key`
- **IAM Roles** para `execution_role`: ARN inyectado desde Seguridad

### Resolución por Clave entre Recursos

Las `named_queries` y `prepared_statements` pueden referenciar workgroups y databases por:
- **Su clave** dentro del mismo módulo (ej. `database_key = "ventas"`)
- **Un nombre directo** preexistente (ej. `database_key = "default"`)

El módulo resuelve automáticamente el nombre real construido con la nomenclatura de gobernanza.

### Convención de Naming

| Recurso | Patrón |
|---------|--------|
| Workgroup | `{client}-{project}-{service}-{env}-wkg-{key}` |
| Database | `{client}_{project}_{service}_{env}_db_{key}` (Athena requiere snake_case) |
| Named Query | `{client}-{project}-{service}-{env}-nq-{key}` |
| Data Catalog | `{client}-{project}-{service}-{env}-dc-{key}` |
| Prepared Statement | `{client}_{project}_{service}_{env}_ps_{key}` (AWS requiere snake_case) |
| Capacity Reservation | `{client}-{project}-{service}-{env}-cr-{key}` |

### bytes_scanned_cutoff_per_query como String

El campo `bytes_scanned_cutoff_per_query` se define como `string` en lugar de `number` porque Terraform convierte valores grandes (> 2^32) a notación científica float (ej. `1.073741824e+10`), lo cual es rechazado por el provider AWS. El módulo acepta el valor como string y lo convierte internamente a entero.

### Defaults Seguros (PC-IAC-020)

- `enforce_workgroup_configuration = true` (los usuarios no pueden sobrescribir la configuración)
- `publish_cloudwatch_metrics_enabled = true` (visibilidad obligatoria)
- `requester_pays_enabled = false` (evita costos cruzados accidentales)

### Validaciones Estrictas

- `encryption_option ∈ {SSE_S3, SSE_KMS, CSE_KMS}`
- Si `encryption_option` es KMS → `kms_key_arn` / `kms_key` es obligatorio
- `target_dpus >= 24` (mínimo de AWS para Capacity Reservations)
- `type` de Data Catalog ∈ `{LAMBDA, GLUE, HIVE, FEDERATED}`
- Nombres de Database solo aceptan `[a-z0-9_]` (requisito de Athena)

## Ejemplo de Ejecución de Query con AWS CLI

```bash
aws athena start-query-execution \
  --query-string "SELECT * FROM cliente_proyecto_servicio_dev_db_ventas LIMIT 10" \
  --work-group "cliente-proyecto-servicio-dev-wkg-analytics" \
  --query-execution-context Database=cliente_proyecto_servicio_dev_db_ventas
```

## Licencia

Copyright © 2026 Pragma S.A. Todos los derechos reservados.
