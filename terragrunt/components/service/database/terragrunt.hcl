terraform {
  source = local.global_vars.locals.environment != "orchestrator" ? "../../../modules//database" : null
}

include {
  path = find_in_parent_folders("root.hcl")
}

locals {
  global_vars  = read_terragrunt_config(find_in_parent_folders("root.hcl"))
  service_vars = read_terragrunt_config(find_in_parent_folders("service.hcl"))

  tags = merge(
    local.global_vars.inputs.tags,
    local.service_vars.inputs.tags,
    {
      component = "database"
    }
  )

}

dependency core_iam {
  config_path = "../../core/iam"
  mock_outputs = {
    db_import_arn      = "mock"
    db_import_name     = "mock"
    rds_backup_arn     = "mock"
    rds_cloudwatch_arn = "mock"
    terraform_arn      = "mock"
  }
}

dependency core_networking {
  config_path = "../../core/networking"
  mock_outputs = {
    private_subnets             = "mock"
    private_subnets_cidr_blocks = "mock"
    public_hosted_zone_id       = "mock"
    public_subnets              = "mock" # @TODO (ABN) burn me once migration is done
    vpc_id                      = "mock"
  }
}

dependency core_security_groups {
  config_path = "../../core/security-groups"
  mock_outputs = {
    db_mysql_sg_id    = "mock"
    db_postgres_sg_id = "mock"
    ec2_sg_id         = "mock"
  }
}

inputs = {
  aurora_postgres_instance_type                            = local.global_vars.locals.aurora_postgres_instance_type
  aurora_postgres_instance_type_ev                         = local.global_vars.locals.aurora_postgres_instance_type_ev
  aurora_postgres_serverless_enabled_sirsi                 = local.global_vars.locals.aurora_postgres_serverless_enabled_sirsi
  aurora_postgres_serverless_min_acu_sirsi                 = local.global_vars.locals.aurora_postgres_serverless_min_acu_sirsi
  aurora_postgres_serverless_max_acu_sirsi                 = local.global_vars.locals.aurora_postgres_serverless_max_acu_sirsi
  aurora_postgres_serverless_instance_count_sirsi          = local.global_vars.locals.aurora_postgres_serverless_instance_count_sirsi
  aurora_postgres_provisioned_instance_count_sirsi         = local.global_vars.locals.aurora_postgres_provisioned_instance_count_sirsi
  aurora_postgres_serverless_enabled_ev                    = local.global_vars.locals.aurora_postgres_serverless_enabled_ev
  aurora_postgres_serverless_min_acu_ev                    = local.global_vars.locals.aurora_postgres_serverless_min_acu_ev
  aurora_postgres_serverless_max_acu_ev                    = local.global_vars.locals.aurora_postgres_serverless_max_acu_ev
  aurora_postgres_serverless_instance_count_ev             = local.global_vars.locals.aurora_postgres_serverless_instance_count_ev
  aurora_postgres_provisioned_instance_count_ev            = local.global_vars.locals.aurora_postgres_provisioned_instance_count_ev
  aurora_postgres_serverless_enabled_find_a_tender         = local.global_vars.locals.aurora_postgres_serverless_enabled_find_a_tender
  aurora_postgres_serverless_min_acu_find_a_tender         = local.global_vars.locals.aurora_postgres_serverless_min_acu_find_a_tender
  aurora_postgres_serverless_max_acu_find_a_tender         = local.global_vars.locals.aurora_postgres_serverless_max_acu_find_a_tender
  aurora_postgres_serverless_instance_count_find_a_tender  = local.global_vars.locals.aurora_postgres_serverless_instance_count_find_a_tender
  aurora_postgres_provisioned_instance_count_find_a_tender = local.global_vars.locals.aurora_postgres_provisioned_instance_count_find_a_tender
  aurora_mysql_engine_version                              = local.global_vars.locals.aurora_mysql_engine_version
  aurora_mysql_family                                      = local.global_vars.locals.aurora_mysql_family
  aurora_mysql_instance_type                               = local.global_vars.locals.aurora_mysql_instance_type
  aurora_mysql_instance_type_fts                           = local.global_vars.locals.aurora_mysql_instance_type_fts
  aurora_mysql_instance_type_cfs                           = local.global_vars.locals.aurora_mysql_instance_type_cfs
  import_data_disk_enabled                                 = local.global_vars.locals.import_data_disk_enabled
  tags                                                     = local.tags

  fts_snapshot_identifier     = local.global_vars.locals.fts_snapshot_identifier
  fts_restore_from_snapshot   = local.global_vars.locals.fts_restore_from_snapshot
  fts_apply_master_password   = local.global_vars.locals.fts_apply_master_password
  sirsi_snapshot_identifier   = local.global_vars.locals.sirsi_snapshot_identifier
  sirsi_restore_from_snapshot = local.global_vars.locals.sirsi_restore_from_snapshot
  ev_snapshot_identifier      = local.global_vars.locals.ev_snapshot_identifier
  ev_restore_from_snapshot    = local.global_vars.locals.ev_restore_from_snapshot

  private_subnet_ids          = dependency.core_networking.outputs.private_subnet_ids
  private_subnets_cidr_blocks = dependency.core_networking.outputs.private_subnets_cidr_blocks
  public_hosted_zone_id       = dependency.core_networking.outputs.public_hosted_zone_id
  public_subnet_ids           = dependency.core_networking.outputs.public_subnet_ids # @TODO (ABN) burn me once migration is done
  vpc_id                      = dependency.core_networking.outputs.vpc_id

  db_mysql_sg_id    = dependency.core_security_groups.outputs.db_mysql_sg_id
  db_postgres_sg_id = dependency.core_security_groups.outputs.db_postgres_sg_id
  ec2_sg_id         = dependency.core_security_groups.outputs.ec2_sg_id

  role_db_import_arn      = dependency.core_iam.outputs.db_import_arn
  role_db_import_name     = dependency.core_iam.outputs.db_import_name
  role_rds_backup_arn     = dependency.core_iam.outputs.rds_backup_arn
  role_rds_cloudwatch_arn = dependency.core_iam.outputs.rds_cloudwatch_arn
  role_terraform_arn      = dependency.core_iam.outputs.terraform_arn
}
