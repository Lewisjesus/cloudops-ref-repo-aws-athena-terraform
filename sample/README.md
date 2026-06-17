# Ejemplo de Uso del Módulo Athena

Este directorio contiene un ejemplo funcional de cómo consumir el módulo de Athena.

## Estructura

```
sample/
├── README.md           # Este archivo
├── data.tf             # Data sources para obtener IDs dinámicos
├── locals.tf           # Transformaciones e inyección de IDs
├── main.tf             # Invocación del módulo padre
├── outputs.tf          # Outputs del ejemplo
├── providers.tf        # Configuración del provider
├── terraform.tfvars    # Valores de ejemplo (versionable - sin secretos)
└── variables.tf        # Variables del ejemplo
```

## Estrategia gitflow para `.tfvars`

El `.gitignore` por defecto excluye `*.tfvars` para evitar versionar secretos.
En este módulo el `sample/terraform.tfvars` SÍ se versiona como plantilla
(los IDs sensibles se inyectan vía data sources en `locals.tf`).

Patrón recomendado por ambiente:

```
sample/
├── terraform.tfvars     # plantilla genérica (versionada)
├── dev.tfvars           # valores específicos dev (versionar en branch develop)
├── qa.tfvars            # valores específicos qa (versionar en branch release)
├── pdn.tfvars           # valores específicos pre-pdn
└── prod.tfvars          # valores específicos prod (versionar en branch main)
```

Y consumirlo:

```bash
terraform plan  -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

## Requisitos Previos

1. AWS CLI configurado con credenciales válidas
2. Recursos base ya desplegados:
   - Bucket S3 para resultados de Athena
   - Bucket S3 con los datos a consultar
   - KMS Key (puede ser una custom o `alias/aws/s3`)
   - IAM Role para PySpark (si se usa `PySpark engine version 3`)

## Variables de Recursos Externos

El sample permite configurar los recursos externos de forma flexible:

### Global (para workgroups)

| Variable | Descripción | Default (si vacío) |
|----------|-------------|-------------------|
| `s3_bucket_athena_results` | Bucket S3 para resultados de queries | `<client>-<project>-<env>-s3-athena-results` |

### Por Database

Cada database define su propio bucket y KMS key dentro de su configuración:

| Campo | Descripción |
|-------|-------------|
| `bucket_name` | Nombre del bucket S3 donde residen los datos de esta database |
| `encryption_configuration.kms_key_alias` | Alias de la KMS Key para cifrado de esta database (ej. `alias/aws/s3`) |

Esto permite que cada database apunte a un bucket y KMS diferente, siguiendo las buenas prácticas de segregación de datos.

## Ejecución

```bash
# Inicializar Terraform
terraform init

# Revisar el plan
terraform plan -var-file="terraform.tfvars"

# Aplicar los cambios
terraform apply -var-file="terraform.tfvars"
```

## Patrón de Transformación (PC-IAC-026)

Este ejemplo sigue el patrón obligatorio:

```
terraform.tfvars → variables.tf → data.tf → locals.tf → main.tf → ../
```

1. `terraform.tfvars`: Configuración declarativa sin IDs hardcodeados
2. `data.tf`: Consulta de recursos existentes (buckets, KMS) con nombres configurables
3. `locals.tf`: Transformación e inyección de IDs dinámicos
4. `main.tf`: Invocación limpia del módulo padre

## Ejemplo de `terraform.tfvars`

```hcl
client      = "pragma"
project     = "test"
service     = "app"
environment = "dev"
region      = "us-east-1"

# Recursos externos (global para workgroups)
s3_bucket_athena_results = "pragma-test-dev-s3-athena-results"

athena_workgroups = {
  "analytics" = {
    description   = "Workgroup principal de analitica"
    state         = "ENABLED"
    force_destroy = false

    configuration = {
      bytes_scanned_cutoff_per_query     = "10737418240" # 10 GB
      enforce_workgroup_configuration    = true
      publish_cloudwatch_metrics_enabled = true
      requester_pays_enabled             = false

      engine_version = {
        selected_engine_version = "Athena engine version 3"
      }

      result_configuration = {
        output_location = "" # se inyecta desde locals.tf

        encryption_configuration = {
          encryption_option = "SSE_KMS"
          kms_key_arn       = "" # se inyecta desde data source
        }
      }
    }

    additional_tags = {
      Workload = "bi-reports"
    }
  }

  "datascience" = {
    description   = "Workgroup para queries exploratorias del equipo de Data Science"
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
        output_location = ""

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

athena_databases = {
  "ventas" = {
    bucket_name   = "pragma-test-dev-s3-datalake"
    comment       = "Database de ventas"
    force_destroy = true

    encryption_configuration = {
      encryption_option = "SSE_KMS"
      kms_key_alias     = "alias/aws/s3"
    }
  }
}

athena_named_queries = {
  "top_clientes" = {
    database_key = "ventas"
    workgroup    = "analytics"
    description  = "Top 10 clientes del ultimo mes"
    query        = "SELECT cliente_id, SUM(total) AS total FROM ventas GROUP BY cliente_id ORDER BY total DESC LIMIT 10"
  }

  "ventas_por_region" = {
    database_key = "ventas"
    workgroup    = "analytics"
    description  = "Resumen de ventas agrupadas por region"
    query        = "SELECT region, SUM(total) AS total FROM ventas GROUP BY region ORDER BY total DESC"
  }

  "conteo_registros" = {
    database_key = "ventas"
    workgroup    = "analytics"
    description  = "Conteo total de registros en la tabla ventas"
    query        = "SELECT COUNT(*) AS total_registros FROM ventas"
  }
}

athena_data_catalogs = {
  "glue_main" = {
    description = "Catalogo Glue principal"
    type        = "GLUE"
    parameters = {
      "catalog-id" = "123456789012"
    }
  }
}

athena_prepared_statements = {
  "ventas_por_fecha" = {
    workgroup_key   = "analytics"
    description     = "Consulta ventas por rango de fechas (parametrizada)"
    query_statement = "SELECT * FROM ventas WHERE fecha BETWEEN ? AND ?"
  }
}

athena_capacity_reservations = {}
```

## Notas

- Cada database define su propio `bucket_name` y `kms_key_alias`, permitiendo segregación de datos
- Los IDs de buckets y KMS keys se obtienen dinámicamente mediante data sources por database
- El bucket de resultados (`s3_bucket_athena_results`) es global para todos los workgroups
- Las named queries y prepared statements referencian workgroups/databases por su clave
- La región se aplica como `default_tag` y se propaga a todos los recursos
- Los workgroups con `PySpark engine version 3` requieren un `execution_role` obligatorio
- `bytes_scanned_cutoff_per_query` se define como `string` para evitar problemas con valores grandes
- Los nombres de Prepared Statements usan snake_case (requisito del regex de AWS)
