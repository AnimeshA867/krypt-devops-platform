output "postgres-secret_arn" {
  value = aws_secretsmanager_secret.postgres-secret.arn
}

output "rabbitmq-secret_arn" {
  value = aws_secretsmanager_secret.rabbitmq-secret.arn

}

output "redis-secret_arn" {
  value = aws_secretsmanager_secret.redis-secret.arn
}

output "jwt-secret_arn" {
  value = aws_secretsmanager_secret.jwt-secret.arn
}
