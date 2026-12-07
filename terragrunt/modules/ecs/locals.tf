locals {

  aspcore_environment          = "Aws${title(var.environment)}"
  cognito_enabled              = contains(["development", "staging"], var.environment)
  fts_main_cluster_id          = "${var.product.resource_name}-fts-cluster"
  fts_cluster_id               = aws_ecs_cluster.fts.id
  fts_cluster_name             = aws_ecs_cluster.fts.name
  fts_ecs_listener_arn         = aws_lb_listener.ecs_fts.arn
  internal_prefix              = length("internal.${var.public_domain}") > 64 ? "in" : "internal"
  internal_domain              = "${local.internal_prefix}.${var.public_domain}"
  internal_ecs_listener_arn    = aws_lb_listener.ecs_internal.arn
  use_internal_service_urls    = false # var.use_internal_service_urls != null ? var.use_internal_service_urls : contains(["development", "staging", "integration"], var.environment)
  use_internal_issuer          = false # var.use_internal_issuer != null ? var.use_internal_issuer : contains(["development", "staging", "integration"], var.environment)
  main_cluster_id              = aws_ecs_cluster.sirsi.id
  main_cluster_name            = aws_ecs_cluster.sirsi.name
  main_ecs_listener_arn        = aws_lb_listener.ecs.arn
  name_prefix                  = var.product.resource_name
  name_prefix_fts              = "${local.name_prefix}-fts"
  name_prefix_php              = "${local.name_prefix}-php"
  php_cluster_id               = aws_ecs_cluster.php.id
  php_cluster_name             = aws_ecs_cluster.php.name
  php_ecs_listener_arn         = aws_lb_listener.ecs_php.arn
  unauthenticated_assets_paths = ["/one-login/back-channel-sign-out", "/assets/*", "/css/*", "/manifest.json"]

  fts_host_headers = distinct(compact(concat(["${var.service_configs.fts.name}.${var.public_domain}"], var.fts_extra_host_headers)))

  dynamic_contracting_authority_enabled    = contains(["development"], var.environment)
  procurement_transfer_enabled             = contains(["development", "staging", "integration", "production"], var.environment)
  features_procurement_transfer            = contains(["development", "staging", "integration", "production"], var.environment)
  procurement_dashboards_enabled           = !contains(["staging", "integration", "production"], var.environment)
  features_procurement_dashboards          = true
  uk6_direct_award_justification           = contains(["development", "staging", "integration", "production"], var.environment)
  procurement_transfer_policy_go_live_date = contains(["development", "staging"], var.environment) ? "2026-10-23" : "2026-12-03"
  procurement_transfer_use_queue           = false
  submission_log_dotnet_enabled            = contains(["development"], var.environment)
  submission_log_globally_enabled          = contains(["integration"], var.environment)

  db_ev_password              = "${local.db_ev_secret_arn}:password::"
  db_ev_secret_arn            = var.db_ev_cluster_credentials_arn
  db_ev_username              = "${local.db_ev_secret_arn}:username::"
  db_fts_password             = "${local.db_fts_secret_arn}:password::"
  db_fts_secret_arn           = var.db_fts_cluster_credentials_arn
  db_fts_username             = "${local.db_fts_secret_arn}:username::"
  db_find_a_tender_password   = "${local.db_find_a_tender_secret_arn}:password::"
  db_find_a_tender_secret_arn = var.db_find_a_tender_cluster_credentials_arn
  db_find_a_tender_username   = "${local.db_find_a_tender_secret_arn}:username::"
  db_sirsi_password           = "${local.db_sirsi_secret_arn}:password::"
  db_sirsi_secret_arn         = var.db_sirsi_cluster_credentials_arn
  db_sirsi_username           = "${local.db_sirsi_secret_arn}:username::"

  ecr_urls = {
    for task in local.tasks : task => "${local.orchestrator_account_id}.dkr.ecr.eu-west-2.amazonaws.com/cdp-${task}"
  }

  one_login = {
    credential_locations = {
      account_url = "${data.aws_secretsmanager_secret.one_login_credentials.arn}:AccountUrl::"
      authority   = "${data.aws_secretsmanager_secret.one_login_credentials.arn}:Authority::"
      client_id   = "${data.aws_secretsmanager_secret.one_login_credentials.arn}:ClientId::"
      private_key = "${data.aws_secretsmanager_secret.one_login_credentials.arn}:PrivateKey::"
    }
  }

  orchestrator_account_id = var.account_ids["orchestrator"]

  orchestrator_sirsi_service_version = data.aws_ssm_parameter.orchestrator_sirsi_service_version.value

  service_version_sirsi = var.pinned_service_version_sirsi == null ? local.orchestrator_sirsi_service_version : var.pinned_service_version_sirsi

  shared_sessions_enabled    = true
  ssm_data_protection_prefix = "${local.name_prefix}-ec-sessions"

  migration_configs_sirsi = {
    for name, config in var.service_configs :
    config.name => config if config.type == "db-migration" && config.cluster == "sirsi"
  }

  one_off_task_configs = {
    for name, config in var.service_configs :
    config.name => config if config.type == "one-off-task" && config.desired_count > 0
  }

  # Map one-off task names to their ECS task definition ARNs (used by Step Functions runners).
  ocds_export_seeder_enabled = var.service_configs.ocds_export_seeder.desired_count > 0
  e2e_nightly_dev_enabled    = var.service_configs.e2e_nightly_dev.desired_count > 0

  one_off_task_definition_arns = merge(
    local.ocds_export_seeder_enabled ? {
      (var.service_configs.ocds_export_seeder.name) = module.ecs_task_fts_ocds_export_seeder[0].task_definition_arn
    } : {},
    local.e2e_nightly_dev_enabled ? {
      (var.service_configs.e2e_nightly_dev.name) = module.ecs_task_e2e_nightly_dev[0].task_definition_arn
    } : {},
  )

  # Restrict to only the one-off tasks we can map to a task definition.
  one_off_task_configs_mapped = {
    for name, cfg in local.one_off_task_configs :
    name => cfg if contains(keys(local.one_off_task_definition_arns), name)
  }

  # Step Function "run task" runners (db-migrations + one-off tasks).
  runnable_task_runners = merge(
    # Sirsi cluster db-migrations created via the for_each module.
    {
      for name, cfg in local.migration_configs_sirsi :
      name => {
        cluster         = local.main_cluster_name
        task_definition = module.ecs_migration_tasks[name].task_definition_arn
      }
    },
    # Special-case db-migrations in other clusters.
    {
      (var.service_configs.cfs_migrations.name) = {
        cluster         = local.php_cluster_name
        task_definition = module.ecs_migration_task_cfs.task_definition_arn
      }
      (var.service_configs.fts_migrations.name) = {
        cluster         = local.php_cluster_name
        task_definition = module.ecs_migration_task_fts.task_definition_arn
      }
      (var.service_configs.fts_findtender_migrations.name) = {
        cluster         = local.fts_cluster_name
        task_definition = module.ecs_migration_task_fts_postgres.task_definition_arn
      }
    },
    # One-off tasks (run manually for now while not deployed to higher envs).
    {
      for name, cfg in local.one_off_task_configs_mapped :
      name => {
        cluster         = cfg.cluster == "sirsi-php" ? local.php_cluster_name : cfg.cluster == "fts" ? local.fts_cluster_name : local.main_cluster_name
        task_definition = local.one_off_task_definition_arns[name]
      }
    }
  )

  send_notify_emails_enabled_accounts = ["development", "staging", "integration", "production"]
  send_notify_emails                  = contains(local.send_notify_emails_enabled_accounts, var.environment)

  service_configs = {
    for name, config in var.service_configs :
    config.name => {
      for key, value in config :
      key => value if value != null
    } if contains(["service", "web-service"], config.type)
  }

  internal_service_urls = {
    for name, config in local.service_configs :
    config.name => "https://${config.name}.${local.internal_domain}"
  }

  public_service_urls = {
    for name, config in local.service_configs :
    config.name => "https://${config.name}.${var.public_domain}"
  }

  service_configs_php = {
    for name, config in var.service_configs :
    config.name => {
      for key, value in config :
      key => value if value != null
    } if contains(["service", "web-service"], config.type) && config.cluster == "sirsi-php"
  }

  service_configs_fts = {
    for name, config in var.service_configs :
    config.name => {
      for key, value in config :
      key => value if value != null
    } if contains(["service", "web-service"], config.type) && config.cluster == "fts"
  }

  service_ports = {
    "cluster:sirsi"           = 8080
    "cluster:fts"             = 8080
    "cluster:sirsi-php"       = 8070
    "service:fts-healthcheck" = 8071
    "service:cfs"             = 8060
  }

  service_ports_by_service = {
    for name, config in var.service_configs :
    config.name => lookup(
      local.service_ports,
      "service:${config.name}",
      local.service_ports["cluster:${config.cluster}"]
    )
  }

  tasks = [
    for name, config in var.service_configs :
    config.name
  ]

  waf_enabled = true

  # @TODO (ABN) DP-1747 Remove env-based logic and these locals as well as old source of FTS configs once migration is completed
  fts_service_url                   = var.environment == "development" ? "https://fts.${var.public_domain}" : data.aws_secretsmanager_secret_version.fts_service_url.secret_string
  onelogin_logout_notification_urls = var.environment == "development" ? "https://fts.${var.public_domain}" : join(",", var.onelogin_logout_notification_urls)

  ses_identity_domain = var.is_production ? replace(var.public_domain, "supplier-information.", "") : var.public_domain

  overwrite_to_new_fts_paths = [
    "/account*",
    "/api/cpv-codes/search*",
    "/assets/*",
    "/change-language/*",
    "/commercial-tools*",
    "/contracts/*",
    "/cookies*",
    "/css/*",
    "/favicon.ico",
    "/help*",
    "/images/*",
    "/info/*",
    "/js/*",
    "/notices/*",
    "/one-login/*",
    "/pcr-2015*",
    "/search/commercial-tools*",
    "/search/contracts*",
    "/search/notices*",
    "/search/opportunities*",
    "/session-timeout-keep-alive*",
    "/signin-oidc*",
    "/signout-callback-oidc*",
  ]

  overwrite_to_new_fts_paths_per_rule = max(1, 5 - length(var.fts_extra_domains))
  overwrite_to_new_fts_path_groups    = chunklist(local.overwrite_to_new_fts_paths, local.overwrite_to_new_fts_paths_per_rule)

  ocds_exports_oidc_client_id    = local.ocds_exports_oidc_params.CLIENT_ID
  ocds_exports_oidc_issuer_url   = local.ocds_exports_oidc_params.ISSUER_URL
  ocds_exports_oidc_params       = jsondecode(data.aws_secretsmanager_secret_version.ocds_exports_oidc_params.secret_string)
  ocds_exports_oidc_provider_url = trimsuffix(local.ocds_exports_oidc_issuer_url, "/") # AWS will reject some values with trailing / as InvalidInput.
}
