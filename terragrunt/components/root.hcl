locals {

  account_ids = {
    for name, env in local.environments : name => env.account_id
  }

  cidr_b_production   = 1
  cidr_b_staging      = 2
  cidr_b_development  = 3
  cidr_b_integration  = 4
  cidr_b_orchestrator = 5

  environment = get_env("TG_ENVIRONMENT", "development")

  is_production = contains(["production"], local.environment)

  environments = {

    orchestrator = {
      cidr_block             = "10.${local.cidr_b_orchestrator}.0.0/16"
      account_id             = 891377225335
      name                   = "orchestrator"
      postgres_instance_type = "db.t4g.micro"
      private_subnets = [
        "10.${local.cidr_b_orchestrator}.101.0/24",
        "10.${local.cidr_b_orchestrator}.102.0/24",
        "10.${local.cidr_b_orchestrator}.103.0/24"
      ]
      public_subnets = [
        "10.${local.cidr_b_orchestrator}.1.0/24",
        "10.${local.cidr_b_orchestrator}.2.0/24",
        "10.${local.cidr_b_orchestrator}.3.0/24"
      ]
      redis_node_type = "cache.t2.micro"
    }

    development = {
      cidr_block                  = "10.${local.cidr_b_development}.0.0/16"
      account_id                  = 471112892058
      canary_schedule_expression  = "rate(30 minutes)" # "cron(15 7,11,15 ? * MON-FRI)" # UTC+0
      cfs_extra_domains           = ["www-development.contractsfinder.service.gov.uk"]
      fts_apply_master_password   = false
      fts_clamav_enabled          = true
      fts_extra_domains           = ["www-development.find-tender.service.gov.uk"]
      fts_restore_from_snapshot   = false
      fts_snapshot_identifier     = null
      sirsi_restore_from_snapshot = false
      sirsi_snapshot_identifier   = null
      ev_restore_from_snapshot    = false
      ev_snapshot_identifier      = null
      mail_from_domains           = []
      mysql_aurora_engine_version = "5.7.mysql_aurora.2.12.5"
      mysql_aurora_family         = "aurora-mysql5.7"
      mysql_aurora_instance_type  = "db.r5.large"
      import_data_disk_enabled    = false
      name                        = "dev"
      onelogin_logout_notification_urls = [
        "https://test-findtender.nqc.com/auth/backchannellogout"
      ]
      opensearch_availability_zone_count  = 2
      opensearch_dedicated_master_count   = 3
      opensearch_dedicated_master_enabled = true
      opensearch_dedicated_master_type    = "t3.small.search"
      opensearch_instance_count           = 2
      opensearch_instance_type            = "t3.medium.search"
      grafana_db_instance_type            = "db.t4g.small"
      grafana_db_multi_az                 = false
      pinned_service_version_cfs          = null
      pinned_service_version_fts          = null
      pinned_service_version              = null
      postgres_instance_type              = "db.t4g.micro"
      postgres_aurora_instance_type       = "db.r5.large"
      postgres_aurora_serverless          = {
        sirsi         = { enabled = true, min_acu = 0.5, max_acu = 8, instance_count = 2, provisioned_instance_count = 0 }
        ev            = { enabled = true, min_acu = 0.5, max_acu = 8, instance_count = 2, provisioned_instance_count = 0 }
        find_a_tender = { enabled = true, min_acu = 0.5, max_acu = 8, instance_count = 2, provisioned_instance_count = 0 }
      }
      private_subnets = [
        "10.${local.cidr_b_development}.101.0/24",
        "10.${local.cidr_b_development}.102.0/24",
        "10.${local.cidr_b_development}.103.0/24"
      ]
      public_subnets = [
        "10.${local.cidr_b_development}.1.0/24",
        "10.${local.cidr_b_development}.2.0/24",
        "10.${local.cidr_b_development}.3.0/24"
      ]
      redis_node_type = "cache.t3.small"
    }

    staging = {
      cidr_block                     = "10.${local.cidr_b_staging}.0.0/16"
      account_id                     = 905418042182
      canary_schedule_expression     = "rate(30 minutes)"
      cfs_extra_domains              = ["www-preview.contractsfinder.service.gov.uk"]
      fts_apply_master_password      = false
      fts_clamav_enabled             = true
      fts_extra_domains              = ["www-staging.find-tender.service.gov.uk"]
      fts_restore_from_snapshot      = false
      fts_snapshot_identifier        = null
      sirsi_restore_from_snapshot    = false
      sirsi_snapshot_identifier      = null
      ev_restore_from_snapshot       = false
      ev_snapshot_identifier         = null
      name                           = "staging"
      mail_from_domains              = []
      mysql_aurora_engine_version    = "5.7.mysql_aurora.2.12.5"
      mysql_aurora_family            = "aurora-mysql5.7"
      mysql_aurora_instance_type     = "db.r5.large"
      mysql_aurora_instance_type_fts = "db.r5.8xlarge"
      mysql_aurora_instance_type_cfs = "db.r5.large"
      import_data_disk_enabled       = false
      onelogin_logout_notification_urls = [
        "https://www-staging.find-tender.service.gov.uk/auth/backchannellogout",
        "https://fts.staging.supplier-information.find-tender.service.gov.uk/auth/backchannellogout"
      ]
      opensearch_availability_zone_count  = 3
      opensearch_dedicated_master_count   = 3
      opensearch_dedicated_master_enabled = true
      opensearch_dedicated_master_type    = "m6g.large.search"
      opensearch_instance_count           = 3
      opensearch_instance_type            = "m6g.large.search"
      grafana_db_instance_type            = "db.t4g.small"
      grafana_db_multi_az                 = true
      pinned_service_version_cfs          = "1.3.0"
      pinned_service_version_fts          = "4.0.0-rc.4"
      pinned_service_version              = "1.4.2"
      postgres_instance_type              = "db.t4g.micro"
      postgres_aurora_instance_type       = "db.r5.8xlarge"
      postgres_aurora_instance_type_ev    = "db.r5.4xlarge"
      postgres_aurora_serverless          = {
        sirsi         = { enabled = true, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 0 }
        ev            = { enabled = true, min_acu = 1, max_acu = 64, instance_count = 2, provisioned_instance_count = 0 }
        find_a_tender = { enabled = true, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 0 }
      }
      private_subnets = [
        "10.${local.cidr_b_staging}.101.0/24",
        "10.${local.cidr_b_staging}.102.0/24",
        "10.${local.cidr_b_staging}.103.0/24"
      ]
      public_subnets = [
        "10.${local.cidr_b_staging}.1.0/24",
        "10.${local.cidr_b_staging}.2.0/24",
        "10.${local.cidr_b_staging}.3.0/24"
      ]
      redis_node_type = "cache.r5.xlarge"
    }

    integration = {
      cidr_block                  = "10.${local.cidr_b_integration}.0.0/16"
      account_id                  = 767397666448
      canary_schedule_expression  = "rate(30 minutes)"
      cfs_extra_domains           = ["www-integration.contractsfinder.service.gov.uk"]
      fts_apply_master_password   = false
      fts_clamav_enabled          = true
      fts_extra_domains           = ["www-tpp.find-tender.service.gov.uk"]
      fts_restore_from_snapshot   = false
      fts_snapshot_identifier     = null
      sirsi_restore_from_snapshot = false
      sirsi_snapshot_identifier   = null
      ev_restore_from_snapshot    = false
      ev_snapshot_identifier      = null
      mail_from_domains           = []
      mysql_aurora_engine_version = "5.7.mysql_aurora.2.12.5"
      mysql_aurora_family         = "aurora-mysql5.7"
      mysql_aurora_instance_type  = "db.r5.xlarge"
      import_data_disk_enabled    = false
      name                        = "integration"
      onelogin_logout_notification_urls = [
        "https://truk-alpha.nqc.com/auth/backchannellogout",
        "https://truk-performance.nqc.com/auth/backchannellogout",
        "https://truk-prod.nqc.com/auth/backchannellogout",
        "https://www-tpp-preview.find-tender.service.gov.uk/auth/backchannellogout",
        "https://www-tpp.find-tender.service.gov.uk/auth/backchannellogout",
        "https://fts.integration.supplier-information.find-tender.service.gov.uk/auth/backchannellogout"
      ]
      opensearch_availability_zone_count  = 2
      opensearch_dedicated_master_count   = 3
      opensearch_dedicated_master_enabled = true
      opensearch_dedicated_master_type    = "t3.small.search"
      opensearch_instance_count           = 2
      opensearch_instance_type            = "t3.medium.search"
      grafana_db_instance_type            = "db.t4g.small"
      grafana_db_multi_az                 = false
      pinned_service_version_cfs          = "1.3.0"
      pinned_service_version_fts          = "3.6.3.rc-1"
      pinned_service_version              = "gca-cdp-integration-2026-12-09-cdp-claims"
      postgres_instance_type              = "db.t4g.micro"
      postgres_aurora_instance_type       = "db.r5.large"
      postgres_aurora_serverless          = {
        sirsi         = { enabled = false, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 2 }
        ev            = { enabled = false, min_acu = 1, max_acu = 64, instance_count = 2, provisioned_instance_count = 2 }
        find_a_tender = { enabled = false, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 2 }
      }
      private_subnets = [
        "10.${local.cidr_b_integration}.101.0/24",
        "10.${local.cidr_b_integration}.102.0/24",
        "10.${local.cidr_b_integration}.103.0/24"
      ]
      public_subnets = [
        "10.${local.cidr_b_integration}.1.0/24",
        "10.${local.cidr_b_integration}.2.0/24",
        "10.${local.cidr_b_integration}.3.0/24"
      ]
      redis_node_type = "cache.t3.medium"
    }

    production = {
      cidr_block                  = "10.${local.cidr_b_production}.0.0/16"
      account_id                  = 471112843276
      canary_schedule_expression  = "rate(15 minutes)"
      cfs_extra_domains           = ["www.contractsfinder.service.gov.uk"]
      fts_apply_master_password   = false
      fts_clamav_enabled          = true
      fts_extra_domains           = ["www.find-tender.service.gov.uk", "find-tender.service.gov.uk"]
      fts_restore_from_snapshot   = false
      fts_snapshot_identifier     = null
      sirsi_restore_from_snapshot = false
      sirsi_snapshot_identifier   = null
      ev_restore_from_snapshot    = false
      ev_snapshot_identifier      = null
      mail_from_domains           = ["find-tender.service.gov.uk", "contractsfinder.service.gov.uk"]
      mysql_aurora_engine_version = "5.7.mysql_aurora.2.12.5"
      mysql_aurora_family         = "aurora-mysql5.7"
      mysql_aurora_instance_type  = "db.r5.8xlarge"
      mysql_aurora_instance_type_fts = "db.r5.12xlarge"
      mysql_aurora_instance_type_cfs = "db.r5.8xlarge"
      import_data_disk_enabled    = false
      name                        = "production"
      onelogin_logout_notification_urls = [
        "https://www.find-tender.service.gov.uk/auth/backchannellogout",
        "https://fts.supplier-information.find-tender.service.gov.uk/auth/backchannellogout"
      ],
      opensearch_availability_zone_count  = 3
      opensearch_dedicated_master_count   = 3
      opensearch_dedicated_master_enabled = true
      opensearch_dedicated_master_type    = "m6g.large.search"
      opensearch_instance_count           = 3
      opensearch_instance_type            = "m6g.large.search"
      grafana_db_instance_type            = "db.t4g.small"
      grafana_db_multi_az                 = true
      pinned_service_version_cfs          = "1.3.0"
      pinned_service_version_fts          = "3.6.2"
      pinned_service_version              = "1.4.2"
      postgres_instance_type              = "db.t4g.micro"
      postgres_aurora_instance_type       = "db.r5.8xlarge"
      postgres_aurora_instance_type_ev    = "db.r5.4xlarge"
      postgres_aurora_serverless          = {
        sirsi         = { enabled = false, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 2 }
        ev            = { enabled = false, min_acu = 1, max_acu = 64, instance_count = 2, provisioned_instance_count = 2 }
        find_a_tender = { enabled = false, min_acu = 2, max_acu = 128, instance_count = 2, provisioned_instance_count = 2 }
      }
      private_subnets = [
        "10.${local.cidr_b_production}.101.0/24",
        "10.${local.cidr_b_production}.102.0/24",
        "10.${local.cidr_b_production}.103.0/24"
      ]
      public_subnets = [
        "10.${local.cidr_b_production}.1.0/24",
        "10.${local.cidr_b_production}.2.0/24",
        "10.${local.cidr_b_production}.3.0/24"
      ]
      redis_node_type = "cache.r5.xlarge"
    }
  }

  aurora_mysql_engine_version                              = try(local.environments[local.environment].mysql_aurora_engine_version, "8.0.mysql_aurora.3.07.1")
  aurora_mysql_family                                      = try(local.environments[local.environment].mysql_aurora_family, "aurora-mysql8.0")
  aurora_mysql_instance_type                               = try(local.environments[local.environment].mysql_aurora_instance_type, local.aurora_postgres_instance_type)
  aurora_mysql_instance_type_fts                           = try(local.environments[local.environment].mysql_aurora_instance_type_fts, local.aurora_mysql_instance_type)
  aurora_mysql_instance_type_cfs                           = try(local.environments[local.environment].mysql_aurora_instance_type_cfs, local.aurora_mysql_instance_type)
  import_data_disk_enabled                                 = try(local.environments[local.environment].import_data_disk_enabled, false)
  aurora_postgres_instance_type                            = try(local.environments[local.environment].postgres_aurora_instance_type, null)
  aurora_postgres_instance_type_ev                         = try(local.environments[local.environment].postgres_aurora_instance_type_ev, local.aurora_postgres_instance_type)
  aurora_postgres_serverless_enabled_sirsi                 = try(local.environments[local.environment].postgres_aurora_serverless.sirsi.enabled, false)
  aurora_postgres_serverless_min_acu_sirsi                 = try(local.environments[local.environment].postgres_aurora_serverless.sirsi.min_acu, null)
  aurora_postgres_serverless_max_acu_sirsi                 = try(local.environments[local.environment].postgres_aurora_serverless.sirsi.max_acu, null)
  aurora_postgres_serverless_instance_count_sirsi          = try(local.environments[local.environment].postgres_aurora_serverless.sirsi.instance_count, 0)
  aurora_postgres_provisioned_instance_count_sirsi         = try(local.environments[local.environment].postgres_aurora_serverless.sirsi.provisioned_instance_count, 2)
  aurora_postgres_serverless_enabled_ev                    = try(local.environments[local.environment].postgres_aurora_serverless.ev.enabled, false)
  aurora_postgres_serverless_min_acu_ev                    = try(local.environments[local.environment].postgres_aurora_serverless.ev.min_acu, null)
  aurora_postgres_serverless_max_acu_ev                    = try(local.environments[local.environment].postgres_aurora_serverless.ev.max_acu, null)
  aurora_postgres_serverless_instance_count_ev             = try(local.environments[local.environment].postgres_aurora_serverless.ev.instance_count, 0)
  aurora_postgres_provisioned_instance_count_ev            = try(local.environments[local.environment].postgres_aurora_serverless.ev.provisioned_instance_count, 2)
  aurora_postgres_serverless_enabled_find_a_tender         = try(local.environments[local.environment].postgres_aurora_serverless.find_a_tender.enabled, false)
  aurora_postgres_serverless_min_acu_find_a_tender         = try(local.environments[local.environment].postgres_aurora_serverless.find_a_tender.min_acu, null)
  aurora_postgres_serverless_max_acu_find_a_tender         = try(local.environments[local.environment].postgres_aurora_serverless.find_a_tender.max_acu, null)
  aurora_postgres_serverless_instance_count_find_a_tender  = try(local.environments[local.environment].postgres_aurora_serverless.find_a_tender.instance_count, 0)
  aurora_postgres_provisioned_instance_count_find_a_tender = try(local.environments[local.environment].postgres_aurora_serverless.find_a_tender.provisioned_instance_count, 2)
  cfs_extra_domains                                        = try(local.environments[local.environment].cfs_extra_domains, [])
  fts_apply_master_password                                = local.fts_snapshot_identifier_env != "" ? true : (local.fts_weekly_refresh_enabled ? true : try(local.environments[local.environment].fts_apply_master_password, false))
  fts_clamav_enabled                                       = try(local.environments[local.environment].fts_clamav_enabled, false)
  fts_extra_domains                                        = try(local.environments[local.environment].fts_extra_domains, [])
  fts_restore_from_snapshot                                = local.fts_snapshot_identifier_env != "" ? true : (local.fts_weekly_refresh_enabled ? true : try(local.environments[local.environment].fts_restore_from_snapshot, false))
  fts_snapshot_identifier                                  = local.fts_snapshot_identifier_env != "" ? local.fts_snapshot_identifier_env : (local.fts_weekly_refresh_enabled ? local.fts_weekly_refresh_snapshot_identifier_raw : try(local.environments[local.environment].fts_snapshot_identifier, null))
  sirsi_restore_from_snapshot                              = try(local.environments[local.environment].sirsi_restore_from_snapshot, false)
  sirsi_snapshot_identifier                                = try(local.environments[local.environment].sirsi_snapshot_identifier, null)
  ev_restore_from_snapshot                                 = try(local.environments[local.environment].ev_restore_from_snapshot, false)
  ev_snapshot_identifier                                   = try(local.environments[local.environment].ev_snapshot_identifier, null)
  mail_from_domains                                        = try(local.environments[local.environment].mail_from_domains, [])
  onelogin_logout_notification_urls                        = try(local.environments[local.environment].onelogin_logout_notification_urls, null)
  opensearch_availability_zone_count                       = try(local.environments[local.environment].opensearch_availability_zone_count, 2)
  opensearch_dedicated_master_count                        = try(local.environments[local.environment].opensearch_dedicated_master_count, 3)
  opensearch_dedicated_master_enabled                      = try(local.environments[local.environment].opensearch_dedicated_master_enabled, true)
  opensearch_dedicated_master_type                         = try(local.environments[local.environment].opensearch_dedicated_master_type, "t3.small.search")
  opensearch_instance_count                                = try(local.environments[local.environment].opensearch_instance_count, 2)
  opensearch_instance_type                                 = try(local.environments[local.environment].opensearch_instance_type, "t3.small.search")
  pinned_service_version                                   = try(local.environments[local.environment].pinned_service_version, null)
  pinned_service_version_cfs                               = try(local.environments[local.environment].pinned_service_version_cfs, null)
  pinned_service_version_fts                               = try(local.environments[local.environment].pinned_service_version_fts, null)
  redis_node_type                                          = try(local.environments[local.environment].redis_node_type, null)

  # Staging weekly refresh uses an SSM parameter to drive the snapshot restore without requiring code changes.
  # The scheduled job sets this parameter before running `terragrunt apply`.
  fts_weekly_refresh_snapshot_parameter_name = "/cdp-sirsi/${local.environment}/fts/weekly_refresh_snapshot_id"
  fts_weekly_refresh_snapshot_identifier_raw = local.environment == "staging" ? trimspace(run_cmd("bash", "-lc", "aws ssm get-parameter --name \"${local.fts_weekly_refresh_snapshot_parameter_name}\" --query Parameter.Value --output text 2>/dev/null || true")) : ""
  fts_snapshot_identifier_env                = local.environment == "staging" ? trimspace(get_env("FTS_SNAPSHOT_IDENTIFIER", "")) : ""
  fts_weekly_refresh_enabled                 = local.environment == "staging" && local.fts_weekly_refresh_snapshot_identifier_raw != ""

  top_level_domain = "supplier-information.find-tender.service.gov.uk"

  product = {
    name               = "CDP SIRSI"
    resource_name      = "cdp-sirsi"
    public_hosted_zone = local.environment == "production" ? local.top_level_domain : "${local.environments[local.environment].name}.${local.top_level_domain}"
  }

  external_product = {
    name                           = "CDP FTS"
    resource_name                  = "cdp-sirsi-ext-fts"
    mysql_access_allowed_ip_ranges = ["0.0.0.0/0"]
  }

  service_configs_base = {
    authority                            = {}
    av_scanner_app                       = {}
    cfs                                  = { desired_count = 3, cpu = local.environment == "production" ? 8192 : 4096, memory = local.environment == "production" ? 16384 : 8192 }
    cfs_migrations                       = { desired_count = 1 }
    cfs_scheduler                        = { desired_count = 1 }
    commercial_tools_app                 = {}
    commercial_tools_api                 = {}
    data_sharing                         = {}
    e2e_nightly_dev                      = { desired_count = local.environment == "development" ? 1 : 0, cpu = 4096, memory = 30720 }
    entity_verification                  = {}
    entity_verification_migrations       = { cpu = 256, memory = 512 }
    forms                                = {}
    fts                                  = { desired_count = local.environment == "production" ? 6 : 3, cpu = local.environment == "production" ? 8192 : 4096, memory = local.environment == "production" ? 16384 : 8192 }
    fts_app                              = { desired_count = 2 }
    fts_healthcheck                      = { desired_count = local.environment == "production" ? 0 : 1 }
    fts_migrations                       = { desired_count = 1 }
    fts_notice_api_dotnet                = { desired_count = local.environment == "development" ? 1 : 0 }
    fts_findtender_migrations            = { cpu = 256, memory = 512 }
    fts_job_scheduler                    = { desired_count = 1 }
    fts_scheduler                        = { desired_count = 1, cpu = 4096, memory = local.environment == "production" ? 16384 : 8192 }
    fts_search_api                       = { desired_count = 2 }
    fts_search_indexer                   = { desired_count = 1, cpu = 4096, memory = 8192 }
    fts_user_api                         = { desired_count = 1 }
    fts_notice_publish_worker            = { desired_count = local.environment == "production" ? 5 : 3, cpu = 4096, memory = local.environment == "production" ? 16384 : 8192 }
    fts_notice_publish_worker_dotnet     = { desired_count = local.environment == "development" ? 1 : 0, cpu = 4096, memory = 8192 }
    fts_notice_render_worker             = { desired_count = local.environment == "production" ? 10 : 1, cpu = 4096, memory = 8192 }
    fts_pdf_render_service               = { desired_count = local.environment == "production" ? 2 : contains(["development", "staging", "integration"], local.environment) ? 1 : 0, cpu = 4096, memory = 8192 }
    ocds_export_seeder                   = { desired_count = 0, cpu = 4096, memory = 8192 }
    ocds_exporter                        = { desired_count = contains(["development", "production"], local.environment) ? 1 : 0, cpu = 4096, memory = 8192 }
    organisation                         = {}
    organisation_app                     = {}
    organisation_information_migrations  = { cpu = 256, memory = 512 }
    outbox_processor_entity_verification = { desired_count = 1 }
    outbox_processor_organisation        = { desired_count = 1 }
    person                               = {}
    scheduled_worker                     = { desired_count = 1 }
    tenant                               = {}
    user_journey_monitoring              = { desired_count = local.environment == "production" ? 1 : 0, cpu = 4096, memory = 8192 }
    user_management_api                  = { desired_count = 0 }
    user_management_app                  = { desired_count = 0 }
    user_management_migrations           = { cpu = 256, memory = 512 }
  }

  desired_counts = {
    orchestrator = 0
    development  = 2
    integration  = 2
    staging      = 2
    production   = 6
  }

  resource_defaults = {
    development  = { cpu = 256, memory = 512 }
    orchestrator = { cpu = 256, memory = 512 }
    integration  = { cpu = 512, memory = 1024 }
    staging      = { cpu = 512, memory = 1024 }
    production   = { cpu = 1024, memory = 2048 }
  }

  service_configs_scaling = {
    for service, config in local.service_configs_base :
    service => merge(
      local.resource_defaults[local.environment],
      { desired_count = local.desired_counts[local.environment] },
      config
    )
  }

  service_configs_common = {
    authority                            = { cluster = "sirsi",     type = "web-service",  name = "authority", listener_priority = 118 }
    av_scanner_app                       = { cluster = "sirsi",     type = "web-service",  name = "av-scanner-app", listener_priority = 112 }
    cfs                                  = { cluster = "sirsi-php", type = "web-service",  name = "cfs", listener_priority = 310 }
    cfs_migrations                       = { cluster = "sirsi-php", type = "db-migration", name = "cfs-migrations" }
    cfs_scheduler                        = { cluster = "sirsi-php", type = "service",      name = "cfs-scheduler" }
    commercial_tools_api                 = { cluster = "sirsi",     type = "web-service",  name = "commercial-tools-api", listener_priority = 113 }
    commercial_tools_app                 = { cluster = "sirsi",     type = "web-service",  name = "commercial-tools-app", listener_priority = 111 }
    data_sharing                         = { cluster = "sirsi",     type = "web-service",  name = "data-sharing", listener_priority = 114 }
    e2e_nightly_dev                      = { cluster = "sirsi-php", type = "one-off-task", name = "e2e-nightly-dev" }
    entity_verification                  = { cluster = "sirsi",     type = "web-service",  name = "entity-verification", listener_priority = 115 }
    entity_verification_migrations       = { cluster = "sirsi",     type = "db-migration", name = "entity-verification-migrations" }
    forms                                = { cluster = "sirsi",     type = "web-service",  name = "forms", listener_priority = 116 }
    fts                                  = { cluster = "sirsi-php", type = "web-service",  name = "fts", listener_priority = 311 }
    fts_app                              = { cluster = "fts",       type = "service",      name = "fts-app", listener_priority = 210 }
    fts_healthcheck                      = { cluster = "sirsi-php", type = "web-service",  name = "fts-healthcheck", listener_priority = 312 }
    fts_migrations                       = { cluster = "sirsi-php", type = "db-migration", name = "fts-migrations" }
    fts_findtender_migrations            = { cluster = "fts",       type = "db-migration", name = "fts-findtender-migrations" }
    fts_notice_api_dotnet                = { cluster = "fts",       type = "service",      name = "fts-notice-api-dotnet", listener_priority = 213 }
    fts_notice_publish_worker            = { cluster = "sirsi-php", type = "service",      name = "fts-notice-publish-worker" }
    fts_notice_publish_worker_dotnet     = { cluster = "fts",       type = "service",      name = "fts-notice-publish-worker-dotnet" }
    fts_notice_render_worker             = { cluster = "sirsi-php", type = "service",      name = "fts-notice-render-worker" }
    fts_pdf_render_service               = { cluster = "sirsi-php", type = "service",      name = "fts-pdf-render-service", listener_priority = 313 }
    fts_job_scheduler                    = { cluster = "sirsi-php", type = "service",      name = "fts-job-scheduler" }
    fts_scheduler                        = { cluster = "sirsi-php", type = "service",      name = "fts-scheduler" }
    fts_search_api                       = { cluster = "fts",       type = "service",      name = "fts-search-api", listener_priority = 211 }
    fts_search_indexer                   = { cluster = "fts",       type = "service",      name = "fts-search-indexer" }
    fts_user_api                         = { cluster = "fts",       type = "service",      name = "fts-user-api", listener_priority = 212 }
    ocds_export_seeder                   = { cluster = "fts",       type = "one-off-task", name = "fts-ocds-export-seeder" }
    ocds_exporter                        = { cluster = "fts",       type = "service",      name = "fts-ocds-exporter" }
    organisation                         = { cluster = "sirsi",     type = "web-service",  name = "organisation", listener_priority = 117 }
    organisation_app                     = { cluster = "sirsi",     type = "web-service",  name = "organisation-app", listener_priority = 110 }
    organisation_information_migrations  = { cluster = "sirsi",     type = "db-migration", name = "organisation-information-migrations" }
    outbox_processor_entity_verification = { cluster = "sirsi",     type = "service",      name = "outbox-processor-entity-verification", listener_priority = 119 }
    outbox_processor_organisation        = { cluster = "sirsi",     type = "service",      name = "outbox-processor-organisation", listener_priority = 120 }
    person                               = { cluster = "sirsi",     type = "web-service",  name = "person", listener_priority = 121 }
    scheduled_worker                     = { cluster = "sirsi",     type = "service",      name = "scheduled-worker", listener_priority = 122 }
    tenant                               = { cluster = "sirsi",     type = "web-service",  name = "tenant", listener_priority = 123 }
    user_journey_monitoring              = { cluster = "sirsi-php", type = "service",      name = "user-journey-monitoring" }
    user_management_api                  = { cluster = "sirsi",     type = "web-service",  name = "user-management-api", listener_priority = 130 }
    user_management_app                  = { cluster = "sirsi",     type = "web-service",  name = "user-management-app", listener_priority = 131 }
    user_management_migrations           = { cluster = "sirsi",     type = "db-migration", name = "user-management-migrations" }
  }

  service_configs = {
    for key, value in local.service_configs_scaling :
    key => merge(value, local.service_configs_common[key])
  }

  tags = {
    environment = local.environment
    managed_by  = "terragrunt"
  }

  tools_configs_common = {
    clamav = {
      cpu    = 1024
      memory = 3072
      name   = "clamav"
      port   = 9001
    }
    clamav_rest = {
      cpu    = 1024
      memory = 3072
      name   = "clamav-rest"
      port   = 9000
    }
    cloud_beaver = {
      cpu    = 1024
      memory = 3072
      name   = "cloud-beaver"
      port   = 8978
    }
    grafana = {
      cpu    = 1024
      memory = 3072
      name   = "grafana"
      port   = 3000
    }
    healthcheck = {
      cpu    = 256
      memory = 512
      name   = "healthcheck"
      port   = 3030
    }
    k6 = {
      name = "k6"
      port = 4040
    }
    opensearch_admin = {
      name = "opensearch-admin"
      port = 5601
    }
    opensearch_gateway = {
      name = "opensearch-gateway"
      port = 5602
    }
    opensearch_debugtask = {
      name = "opensearch-debugtask"
      port = 5603
    }
    s3_uploader = {
      name = "s3-uploader"
      port = 8000
    }
    filestash = {
      name   = "e2e-reports"
      port   = 8334
      cpu    = 256
      memory = 512
    }
  }

  tools_configs = {
    for service, config in local.tools_configs_common :
    service => merge(
      local.resource_defaults[local.environment],
      config
    )
  }

  tg = {
    state_bucket = "tfstate-${local.product.resource_name}-${local.environment}-${local.account_ids[local.environment]}"
    state_key    = "${path_relative_to_include()}/terraform.tfstate"
  }

  versions = {
    postgres_engine = "16.13"
  }

}

remote_state {
  backend = "s3"
  config = {
    bucket                = local.tg.state_bucket
    disable_bucket_update = true
    use_lockfile          = true
    encrypt               = true
    key                   = local.tg.state_key
    region                = "eu-west-2"
  }
  generate = {
    path      = "remote_state.tf"
    if_exists = "overwrite"
  }
}

generate provider {
  path      = "temp_providers.tf"
  if_exists = "overwrite_terragrunt"
  contents  = file("../providers.tf")
}

inputs = {
  aurora_postgres_engine_version      = local.versions.postgres_engine
  environment                         = local.environment
  externals_product                   = local.external_product
  fts_clamav_enabled                  = local.fts_clamav_enabled
  is_production                       = local.is_production
  opensearch_availability_zone_count  = local.opensearch_availability_zone_count
  opensearch_dedicated_master_count   = local.opensearch_dedicated_master_count
  opensearch_dedicated_master_enabled = local.opensearch_dedicated_master_enabled
  opensearch_dedicated_master_type    = local.opensearch_dedicated_master_type
  opensearch_instance_count           = local.opensearch_instance_count
  opensearch_instance_type            = local.opensearch_instance_type
  postgres_instance_type              = local.environments[local.environment].postgres_instance_type
  product                             = local.product
  tags                                = local.tags
  vpc_cidr                            = local.environments[local.environment].cidr_block
  vpc_private_subnets                 = local.environments[local.environment].private_subnets
  vpc_public_subnets                  = local.environments[local.environment].public_subnets
}

terraform {
  extra_arguments disable_input {
    commands  = get_terraform_commands_that_need_input()
    arguments = ["-input=false"]
  }
}
