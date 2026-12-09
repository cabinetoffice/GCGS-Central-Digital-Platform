resource "random_password" "cdp_sirsi_diagnostic_path" {
  length           = 32
  special          = true
  override_special = "-"
}

resource "aws_secretsmanager_secret" "cdp_sirsi_diagnostic_path" {
  name        = "${local.name_prefix}-diagnostic-path"
  description = "Stores the frontend diagnostic path"

  lifecycle {
    prevent_destroy = true # Prevent the secret from being destroyed
  }

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "cdp_sirsi_diagnostic_path" {
  secret_id     = aws_secretsmanager_secret.cdp_sirsi_diagnostic_path.id
  secret_string = "/${random_password.cdp_sirsi_diagnostic_path.result}"
}

module "ecs_service_organisation_app" {
  source = "../ecs-service"

  container_definitions = templatefile(
    "${path.module}/templates/task-definitions/${var.service_configs.organisation_app.name}.json.tftpl",
    {
      ai_tool_enabled                     = true
      application_registry_enabled        = true
      application_registry_web_url        = "https://platform.cdp.codatplat.com/application-registry"
      application_registry_web_admin_url  = "https://platform.cdp.codatplat.com/admin/ApplicationRegistry"
      payments_enabled                    = true
      payments_service_base_url           = var.is_production ? "https://publish-payments.supplier-information.find-tender.service.gov.uk" : "https://aipgmgsy4v.eu-west-2.awsapprunner.com"
      aspcore_environment                 = local.aspcore_environment
      charity_commission_subscription_key = "${data.aws_secretsmanager_secret.charity_commission.arn}:SubscriptionKey::"
      charity_commission_url              = "${data.aws_secretsmanager_secret.charity_commission.arn}:Url::"
      companies_house_url                 = "${data.aws_secretsmanager_secret.companies_house.arn}:Url::"
      companies_house_user                = "${data.aws_secretsmanager_secret.companies_house.arn}:User::"
      cpu                                 = var.service_configs.organisation_app.cpu
      diagnostic_page_enabled             = !var.is_production || var.environment == "integration"
      diagnostic_page_path_arn            = aws_secretsmanager_secret.cdp_sirsi_diagnostic_path.arn
      fts_service_allowed_origins         = join(",", local.fts_service_allowed_origins[var.environment])
      fts_service_url                     = local.fts_service_url
      image                               = local.ecr_urls[var.service_configs.organisation_app.name]
      internal_service_urls               = local.internal_service_urls
      lg_name                             = aws_cloudwatch_log_group.tasks[var.service_configs.organisation_app.name].name
      lg_prefix                           = "app"
      lg_region                           = data.aws_region.current.region
      memory                              = var.service_configs.organisation_app.memory
      name                                = var.service_configs.organisation_app.name
      onelogin_account_url                = local.one_login.credential_locations.account_url
      onelogin_authority                  = local.one_login.credential_locations.authority
      onelogin_client_id                  = local.one_login.credential_locations.client_id
      onelogin_fln_api_key_arn            = data.aws_secretsmanager_secret.one_login_forward_logout_notification_api_key.arn
      onelogin_logout_notification_urls   = local.onelogin_logout_notification_urls
      onelogin_private_key                = local.one_login.credential_locations.private_key
      public_domain                       = var.public_domain
      public_service_urls                 = local.public_service_urls
      queue_av_scanner_url                = var.queue_av_scanner_url
      redis_auth_token_arn                = var.redis_auth_token_arn
      redis_port                          = var.redis_port
      redis_primary_endpoint_address      = var.redis_primary_endpoint
      s3_permanent_bucket                 = module.s3_bucket_permanent.bucket
      s3_staging_bucket                   = module.s3_bucket_staging.bucket
      service_port                        = local.service_ports_by_service[var.service_configs.organisation_app.name]
      service_version                     = local.service_version_sirsi
      shared_sessions_enabled             = local.shared_sessions_enabled
      ssm_data_protection_prefix          = local.ssm_data_protection_prefix
      use_internal_issuer                 = local.use_internal_issuer
      use_internal_service_urls           = local.use_internal_service_urls
      vpc_cidr                            = var.vpc_cider
    }
  )

  allowed_unauthenticated_paths = local.unauthenticated_assets_paths
  cluster_id                    = local.main_cluster_id
  cpu                           = var.service_configs.organisation_app.cpu
  desired_count                 = var.service_configs.organisation_app.desired_count
  ecs_alb_sg_id                 = var.alb_sg_id
  ecs_listener_arn              = local.main_ecs_listener_arn
  ecs_service_base_sg_id        = var.ecs_sg_id
  family                        = "app"
  internal_alb_enabled          = local.use_internal_service_urls
  internal_domain               = local.internal_domain
  internal_listener_arn         = local.internal_ecs_listener_arn
  is_frontend_app               = true
  listener_priority             = var.service_configs.organisation_app.listener_priority
  memory                        = var.service_configs.organisation_app.memory
  name                          = var.service_configs.organisation_app.name
  private_subnet_ids            = var.private_subnet_ids
  product                       = var.product
  public_domain                 = var.public_domain
  role_ecs_task_arn             = var.role_ecs_task_arn
  role_ecs_task_exec_arn        = var.role_ecs_task_exec_arn
  service_port                  = local.service_ports_by_service[var.service_configs.organisation_app.name]
  tags                          = var.tags
  user_pool_arn                 = local.cognito_enabled ? var.user_pool_arn : null
  user_pool_client_id           = local.cognito_enabled ? var.user_pool_client_id : null
  user_pool_domain              = local.cognito_enabled ? var.user_pool_domain : null
  vpc_id                        = var.vpc_id
}
