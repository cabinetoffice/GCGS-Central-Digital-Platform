variable "apply_immediately" {
  description = "Specifies whether any database modifications are applied immediately, or during the next maintenance window"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "The number of days to retain backups for"
  type        = number
  default     = 7
}

variable "copy_tags_to_snapshot" {
  description = "Whether copy all Instance tags to snapshots"
  type        = bool
  default     = false
}

variable "db_name" {
  description = "Data base name"
  type        = string
}

variable "db_parameters_cluster" {
  description = "A map of database parameters to apply to the RDS DB Cluster parameter group. Keys are parameter names, and values are the desired settings."
  type        = map(string)
  default     = {}
}

variable "db_parameters_instance" {
  description = "A map of database parameters to apply to the RDS DB parameter group. Keys are parameter names, and values are the desired settings."
  type        = map(string)
  default     = {}
}

variable "db_sg_id" {
  description = "DB security group ID"
  type        = string
}

variable "deletion_protection" {
  description = "If the DB instance should have deletion protection enabled"
  type        = bool
  default     = true
}

variable "engine" {
  description = "RDS engine"
  type        = string
  default     = "aurora-postgresql"
}

variable "engine_version" {
  description = "DB engine version"
  type        = string
  default     = "16.6"
}

variable "family" {
  description = "The family of the DB parameter group"
  type        = string
}

variable "final_snapshot_identifier" {
  description = "Optional final snapshot identifier used when skip_final_snapshot is false"
  type        = string
  default     = null
}

variable "instance_count" {
  description = ""
  type        = number
  default     = 2
}

variable "instance_type" {
  description = "RDS instance type for individual environments"
  type        = string
}

variable "monitoring_interval" {
  description = "The interval, in seconds, between points when Enhanced Monitoring metrics are collected for the DB instance. To disable collecting Enhanced Monitoring metrics, specify 0."
  type        = number
  default     = 0

  validation {
    condition     = contains([0, 1, 5, 10, 15, 30, 60], var.monitoring_interval)
    error_message = "Invalid value for monitoring_interval. Valid values are: 0, 1, 5, 10, 15, 30, 60 seconds."
  }
}

variable "monitoring_role_arn" {
  description = "The ARN for the IAM role that permits RDS to send enhanced monitoring metrics to CloudWatch Logs. Required if monitoring_interval is greater than 0."
  type        = string
  default     = ""
}

variable "performance_insights_enabled" {
  description = "Enable Performance Insights"
  type        = bool
  default     = true
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "provisioned_promotion_tier_when_serverless_enabled" {
  description = "Promotion tier to apply to provisioned instances when serverless_v2 is enabled (0-15). Higher values make them less likely to be promoted during failover."
  type        = number
  default     = 15

  validation {
    condition     = var.provisioned_promotion_tier_when_serverless_enabled >= 0 && var.provisioned_promotion_tier_when_serverless_enabled <= 15
    error_message = "provisioned_promotion_tier_when_serverless_enabled must be between 0 and 15."
  }
}

variable "publicly_accessible" {
  description = "Control if instance is publicly accessible"
  type        = bool
  default     = false
}

variable "restore_from_snapshot" {
  description = "Whether this cluster is restored from snapshot (affects create-only fields)"
  type        = bool
  default     = false
}

variable "role_terraform_arn" {
  description = "Terraform IAM role ARN"
  type        = string
}

variable "serverless_v2_enabled" {
  description = "Enable Aurora Serverless v2 for this cluster (uses db.serverless instances + serverlessv2 scaling configuration)."
  type        = bool
  default     = false
}

variable "serverless_v2_instance_count" {
  description = "Number of db.serverless instances to add alongside provisioned instances (migration-safe mode)."
  type        = number
  default     = 0

  validation {
    condition     = var.serverless_v2_instance_count >= 0
    error_message = "serverless_v2_instance_count must be >= 0."
  }
}

variable "serverless_v2_instance_identifier_suffix" {
  description = "Suffix used for serverless instance identifiers (e.g. <db_name>-<suffix>-0)."
  type        = string
  default     = "serverless"
}

variable "serverless_v2_max_acu" {
  description = "Aurora Serverless v2 maximum ACUs (max_capacity). Required when serverless_v2_enabled is true."
  type        = number
  default     = null

  validation {
    condition     = !var.serverless_v2_enabled || (var.serverless_v2_max_acu != null && var.serverless_v2_max_acu > 0)
    error_message = "serverless_v2_max_acu must be set to a positive number when serverless_v2_enabled is true."
  }

  validation {
    condition     = !var.serverless_v2_enabled || (var.serverless_v2_min_acu != null && var.serverless_v2_max_acu != null && var.serverless_v2_max_acu >= var.serverless_v2_min_acu)
    error_message = "serverless_v2_max_acu must be >= serverless_v2_min_acu when serverless_v2_enabled is true."
  }
}

variable "serverless_v2_min_acu" {
  description = "Aurora Serverless v2 minimum ACUs (min_capacity). Required when serverless_v2_enabled is true."
  type        = number
  default     = null

  validation {
    condition     = !var.serverless_v2_enabled || (var.serverless_v2_min_acu != null && var.serverless_v2_min_acu > 0)
    error_message = "serverless_v2_min_acu must be set to a positive number when serverless_v2_enabled is true."
  }
}

variable "serverless_v2_promotion_tier_base" {
  description = "Promotion tier for the first serverless instance (0-15). Lower values are preferred for promotion during failover."
  type        = number
  default     = 0

  validation {
    condition     = var.serverless_v2_promotion_tier_base >= 0 && var.serverless_v2_promotion_tier_base <= 15
    error_message = "serverless_v2_promotion_tier_base must be between 0 and 15."
  }

  validation {
    condition     = !var.serverless_v2_enabled || (var.serverless_v2_promotion_tier_base + max(var.serverless_v2_instance_count - 1, 0) <= 15)
    error_message = "serverless_v2_promotion_tier_base + (serverless_v2_instance_count - 1) must be <= 15 when serverless_v2_enabled is true."
  }
}

variable "skip_final_snapshot" {
  description = "Override whether to skip final snapshot on delete"
  type        = bool
  default     = null
}

variable "snapshot_identifier" {
  description = "Optional snapshot identifier/ARN to restore the cluster from"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to all resources in this module"
  type        = map(string)
}
