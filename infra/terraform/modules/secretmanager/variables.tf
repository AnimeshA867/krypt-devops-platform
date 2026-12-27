variable "project" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "postgres_user" {
  description = "Postgres username"
  type        = string
}
variable "postgres_db" {
  description = "Postgres database name"
  type        = string
}

variable "rabbitmq_user" {
  description = "The RabbitMQ username"
  type        = string
}
variable "redis_user" {
  description = "The Redis username"
  type        = string
}


