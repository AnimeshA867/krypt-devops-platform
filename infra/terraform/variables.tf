variable "environment" {
  description = "The environment to deploy to"
  type        = set(string)
  default     = ["production", "staging"]
}

variable "project" {
  description = "The project name"
  type        = string
  default     = "krypt"
}

variable "aws_region" {
  description = "The AWS region to deploy to"
  type        = string
  default     = "us-east-1"
}

variable "postgres_user" {
  description = "The Postgres username"
  type        = string
  default     = "postgres"
}
variable "postgres_db" {
  description = "The Postgres database name"
  type        = string
  default     = "krypt"
}

variable "rabbitmq_user" {
  description = "The RabbitMQ username"
  type        = string
  default     = "rabbitmq"
}
variable "redis_user" {
  description = "The Redis username"
  type        = string
  default     = "redis"
}

