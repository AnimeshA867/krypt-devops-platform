module "secretmanager" {
  for_each      = var.environment
  source        = "./modules/secretmanager"
  project       = var.project
  environment   = each.key
  postgres_user = var.postgres_user
  postgres_db   = var.postgres_db
  rabbitmq_user = var.rabbitmq_user
  redis_user    = var.redis_user
}

module "iam" {
  for_each             = var.environment
  source               = "./modules/iam"
  project              = var.project
  environment          = each.key
  postgres-secret_arn  = module.secretmanager[each.key].postgres-secret_arn
  rabbitmq-secret_arn  = module.secretmanager[each.key].rabbitmq-secret_arn
  redis-secret_arn     = module.secretmanager[each.key].redis-secret_arn
  jwt-secret_arn       = module.secretmanager[each.key].jwt-secret_arn
  krypt-pg-backups_arn = module.s3.krypt-pg-backups_arn
}

module "s3" {
  source = "./modules/s3"
}
