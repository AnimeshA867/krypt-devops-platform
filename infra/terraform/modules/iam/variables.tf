variable "project" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "postgres-secret_arn" {
  description = "The ARN of the Postgres secret"
  type        = string
}

variable "rabbitmq-secret_arn" {
  description = "The ARN of the RabbitMQ secret"
  type        = string
}
variable "redis-secret_arn" {
  description = "The ARN of the Redis secret"
  type        = string
}
variable "jwt-secret_arn" {
  description = "The ARN of the JWT secret"
  type        = string
}
variable "krypt-pg-backups_arn" {
  description = "The ARN of the S3 bucket for Postgres backups"
  type        = string
}
