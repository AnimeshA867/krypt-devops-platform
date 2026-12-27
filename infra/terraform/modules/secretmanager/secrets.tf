resource "random_password" "postgres-password" {
  length  = 32
  special = false
}
resource "random_password" "rabbitmq-password" {
  length  = 32
  special = false
}
resource "random_password" "redis-password" {
  length  = 32
  special = false
}
resource "random_password" "jwt_secret" {
  length  = 64
  special = true
}

resource "aws_secretsmanager_secret" "postgres-secret" {
  name                    = "${var.project}/${var.environment}/postgres"
  description             = "Postgres password for ${var.project} in ${var.environment} environment"
  recovery_window_in_days = 0

}

resource "aws_secretsmanager_secret_version" "postgres-secret-version" {
  secret_id = aws_secretsmanager_secret.postgres-secret.id
  secret_string = jsonencode({
    password     = random_password.postgres-password.result
    username     = var.postgres_user
    database     = var.postgres_db
    DATABASE_URL = "postgresql://${var.postgres_user}:${random_password.postgres-password.result}@postgres:5432/${var.postgres_db}"
  })
}

resource "aws_secretsmanager_secret" "rabbitmq-secret" {
  name                    = "${var.project}/${var.environment}/rabbitmq"
  description             = "RabbitMQ password for ${var.project} in ${var.environment} environment"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "rabbitmq-secret-version" {
  secret_id = aws_secretsmanager_secret.rabbitmq-secret.id
  secret_string = jsonencode({
    password     = random_password.rabbitmq-password.result
    username     = "${var.rabbitmq_user}"
    RABBITMQ_URL = "amqp://${var.rabbitmq_user}:${random_password.rabbitmq-password.result}@rabbitmq:5672/"
  })
}

resource "aws_secretsmanager_secret" "redis-secret" {
  name                    = "${var.project}/${var.environment}/redis"
  description             = "Redis password for ${var.project} in ${var.environment} environment"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "redis-secret-version" {
  secret_id = aws_secretsmanager_secret.redis-secret.id
  secret_string = jsonencode({
    password  = random_password.redis-password.result
    username  = "${var.redis_user}"
    REDIS_URL = "redis://:${random_password.redis-password.result}@redis:6379"
  })
}

resource "aws_secretsmanager_secret" "jwt-secret" {
  name                    = "${var.project}/${var.environment}/jwt"
  description             = "JWT secret for ${var.project} in ${var.environment} environment"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "jwt-secret-version" {
  secret_id = aws_secretsmanager_secret.jwt-secret.id
  secret_string = jsonencode({
    JWT_SECRET = random_password.jwt_secret.result
  })
}
