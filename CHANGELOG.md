# Changelog

Todos los cambios notables en este módulo serán documentados en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/),
y este proyecto adhiere a [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.0] - 2026-05-29

### Changed
- Nomenclatura actualizada de `{client}-{project}-{environment}-<tipo>-{key}` a
  `{client}-{project}-{service}-{environment}-<tipo>-{key}` para incluir el servicio
  como variable de gobernanza
- `bytes_scanned_cutoff_per_query` cambiado de `number` a `string` en `variables.tf`
  para evitar que Terraform convierta valores grandes (> 2^32) a notación científica
  float (`1.073741824e+10`), lo cual es rechazado por el provider AWS
- Naming de Prepared Statements cambiado de `{client}-{project}-{env}-ps-{key}` a
  `{client}_{project}_{env}_ps_{key}` (snake_case) para cumplir con el regex de AWS
  `^[a-zA-Z_][a-zA-Z0-9_@:]{1,256}$` que no permite guiones

### Added
- Variable de gobernanza `service` en `variables.tf` del módulo padre y del sample,
  con validación de longitud máxima de 15 caracteres
- Tag `Service` en `default_tags` del provider del sample
- Variables configurables en el sample para recursos externos:
  `s3_bucket_athena_results` (global para workgroups)
- Campos `bucket_name` y `kms_key_alias` dentro de cada database en el sample,
  permitiendo que cada database apunte a un bucket y KMS diferente
- Data sources dinámicos con `for_each` por database en `sample/data.tf`
  en lugar de data sources globales
- Campo `execution_role` en el tipo de workgroup del sample (`sample/variables.tf`)
- Campo `force_destroy` en el tipo de workgroup del sample (`sample/variables.tf`)
- Ejemplo completo en `sample/terraform.tfvars` con dos workgroups (Athena SQL + PySpark),
  múltiples named queries, data catalog GLUE y prepared statement
- Transformación explícita sin `merge()` en `sample/locals.tf` para preservar tipos
  de datos y evitar conversiones implícitas de Terraform

### Fixed
- Error `Attribute must be a whole number` al usar `bytes_scanned_cutoff_per_query`
  con valores >= 10 GB
- Error de regex en nombres de Prepared Statements que contenían guiones

## [1.0.0] - 2026-04-29

### Added
- Versión inicial del módulo de Amazon Athena
- Soporte para múltiples Workgroups mediante `map(object)` con `for_each`
- Soporte para configuración completa de Workgroup: `bytes_scanned_cutoff_per_query`,
  `enforce_workgroup_configuration`, `publish_cloudwatch_metrics_enabled`,
  `requester_pays_enabled`, `execution_role`
- Soporte para `engine_version` (Athena v2/v3, PySpark v3, AUTO)
- Soporte para `result_configuration` con `output_location`, `expected_bucket_owner`,
  `encryption_configuration` (SSE_S3 / SSE_KMS / CSE_KMS) y `acl_configuration`
- Soporte para `customer_content_encryption_configuration` (CMK)
- Soporte para `identity_center_configuration`
- Soporte para Athena Databases con cifrado opcional, ACL y `expected_bucket_owner`
- Soporte para Athena Named Queries con resolución automática de workgroup/database
  por clave dentro del mismo módulo
- Soporte para Athena Data Catalogs (LAMBDA, GLUE, HIVE, FEDERATED)
- Soporte para Athena Prepared Statements
- Soporte para Athena Capacity Reservations (target_dpus)
- Validaciones estrictas en variables (regex de ARN, contains de enums, longitudes)
- Convención de naming uniforme: `{client}-{project}-{environment}-<tipo>-{key}`
- Snake_case automático para nombres de Database (requisito de Athena)
- Cumplimiento de las 26 reglas PC-IAC de gobernanza
