resource "aws_rds_cluster" "this" {
  apply_immediately                = var.apply_immediately
  backup_retention_period          = var.backup_retention_period
  cluster_identifier               = var.db_name
  copy_tags_to_snapshot            = var.copy_tags_to_snapshot
  database_name                    = var.restore_from_snapshot ? null : replace(var.db_name, "-", "_")
  db_cluster_parameter_group_name  = aws_rds_cluster_parameter_group.this.name
  db_instance_parameter_group_name = aws_db_parameter_group.this.name
  db_subnet_group_name             = aws_db_subnet_group.this.name
  deletion_protection              = var.deletion_protection
  skip_final_snapshot              = coalesce(var.skip_final_snapshot, var.deletion_protection ? false : true)
  final_snapshot_identifier        = var.final_snapshot_identifier
  engine                           = var.engine
  engine_version                   = var.engine_version
  kms_key_id                       = module.storage_encryption_key.key_arn
  manage_master_user_password      = var.restore_from_snapshot ? null : true
  master_username                  = var.restore_from_snapshot ? null : "${replace(var.db_name, "-", "_")}_user"
  preferred_backup_window          = "00:00-02:00"
  preferred_maintenance_window     = "mon:03:00-mon:05:00"
  snapshot_identifier              = var.snapshot_identifier
  storage_encrypted                = true

  vpc_security_group_ids = [var.db_sg_id]

  dynamic "serverlessv2_scaling_configuration" {
    for_each = var.serverless_v2_enabled ? [1] : []
    content {
      min_capacity = var.serverless_v2_min_acu
      max_capacity = var.serverless_v2_max_acu
    }
  }

  tags = merge(
    var.tags,
    {
      Name = replace(var.db_name, "-", "_")
    }
  )
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.db_name}-private-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.db_name}-private-subnet-group"
    }
  )
}

resource "aws_rds_cluster_instance" "this" {
  count = var.instance_count

  cluster_identifier           = aws_rds_cluster.this.id
  db_parameter_group_name      = aws_db_parameter_group.this.name
  engine                       = var.engine
  identifier                   = "${var.db_name}-${count.index}"
  instance_class               = var.instance_type
  promotion_tier               = var.serverless_v2_enabled ? var.provisioned_promotion_tier_when_serverless_enabled : null
  monitoring_interval          = var.monitoring_interval
  monitoring_role_arn          = var.monitoring_role_arn
  performance_insights_enabled = var.performance_insights_enabled
  publicly_accessible          = var.publicly_accessible
  apply_immediately            = var.apply_immediately

  tags = merge(
    var.tags,
    {
      Name = "${replace(var.db_name, "-", "_")}-${count.index}"
    }
  )
}

resource "aws_rds_cluster_instance" "serverless_v2" {
  count = var.serverless_v2_enabled ? var.serverless_v2_instance_count : 0

  cluster_identifier           = aws_rds_cluster.this.id
  db_parameter_group_name      = aws_db_parameter_group.this.name
  engine                       = var.engine
  identifier                   = "${var.db_name}-${var.serverless_v2_instance_identifier_suffix}-${count.index}"
  instance_class               = "db.serverless"
  promotion_tier               = var.serverless_v2_promotion_tier_base + count.index
  monitoring_interval          = var.monitoring_interval
  monitoring_role_arn          = var.monitoring_role_arn
  performance_insights_enabled = var.performance_insights_enabled
  publicly_accessible          = var.publicly_accessible
  apply_immediately            = var.apply_immediately

  tags = merge(
    var.tags,
    {
      Name = "${replace(var.db_name, "-", "_")}-${var.serverless_v2_instance_identifier_suffix}-${count.index}"
    }
  )
}
