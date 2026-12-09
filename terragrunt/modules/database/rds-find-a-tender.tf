module "cluster_find_a_tender" {
  source = "../db-postgres-cluster"

  apply_immediately            = local.is_staging
  backup_retention_period      = local.is_production ? 35 : 1
  db_name                      = local.find_a_tender_cluster_name
  db_parameters_instance       = { "max_connections" : 16000 }
  db_sg_id                     = var.db_postgres_sg_id
  deletion_protection          = true
  engine_version               = var.aurora_postgres_engine_version
  family                       = "aurora-postgresql${floor(var.aurora_postgres_engine_version)}"
  instance_count               = var.aurora_postgres_provisioned_instance_count_find_a_tender
  instance_type                = var.aurora_postgres_instance_type
  monitoring_interval          = local.is_production ? 30 : 0
  monitoring_role_arn          = local.is_production ? var.role_rds_cloudwatch_arn : ""
  performance_insights_enabled = local.is_production || var.aurora_postgres_serverless_enabled_find_a_tender
  private_subnet_ids           = var.private_subnet_ids
  role_terraform_arn           = var.role_terraform_arn
  serverless_v2_enabled        = var.aurora_postgres_serverless_enabled_find_a_tender
  serverless_v2_instance_count = var.aurora_postgres_serverless_instance_count_find_a_tender
  serverless_v2_max_acu        = var.aurora_postgres_serverless_max_acu_find_a_tender
  serverless_v2_min_acu        = var.aurora_postgres_serverless_min_acu_find_a_tender
  tags                         = var.tags
}
