output "krypt_pg_backups_arn" {
  description = "ARN of the Postgres backups S3 bucket"
  value       = module.s3.krypt-pg-backups_arn
}

output "secret_arns" {
  description = "Secrets Manager ARNs per environment"
  value = {
    for env, m in module.secretmanager : env => {
      postgres = m.postgres-secret_arn
      rabbitmq = m.rabbitmq-secret_arn
      redis    = m.redis-secret_arn
      jwt      = m.jwt-secret_arn
    }
  }
}

output "eso_user_access_keys" {
  description = "ESO IAM user access keys per environment"
  value = {
    for env, m in module.iam : env => {
      access_key_id     = m.eso-user-access-key.id
      secret_access_key = m.eso-user-access-key.secret
    }
  }
  sensitive = true
}

output "backup_user_access_keys" {
  description = "Backup IAM user access keys per environment"
  value = {
    for env, m in module.iam : env => {
      access_key_id     = m.backup-user-access-key.id
      secret_access_key = m.backup-user-access-key.secret
    }
  }
  sensitive = true
}
