output "workgroup_names" {
  description = "Nombres de los workgroups creados"
  value       = module.athena.athena_workgroup_names
}

output "database_names" {
  description = "Nombres de las databases creadas"
  value       = module.athena.athena_database_names
}

output "named_query_ids" {
  description = "IDs de las named queries creadas"
  value       = module.athena.athena_named_query_ids
}

output "test_bucket" {
  description = "Bucket S3 usado para la prueba"
  value       = aws_s3_bucket.test_athena.id
}
