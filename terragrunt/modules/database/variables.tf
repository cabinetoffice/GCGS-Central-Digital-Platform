variable "aurora_mysql_engine_version" {
  description = "DB engine version"
  type        = string
}

variable "aurora_mysql_family" {
  description = "DB family"
  type        = string
}

variable "aurora_mysql_instance_type" {
  description = "Aurora MySQL instance type (used for MySQL clusters unless overridden)"
  type        = string
  default     = "db.r5.large"
}

variable "aurora_mysql_instance_type_cfs" {
  description = "CFS Aurora MySQL instance type override (defaults to aurora_mysql_instance_type when null)"
  type        = string
  default     = null
}

variable "aurora_mysql_instance_type_fts" {
  description = "FTS Aurora MySQL instance type override (defaults to aurora_mysql_instance_type when null)"
  type        = string
  default     = null
}

variable "aurora_postgres_engine_version" {
  description = "DB engine version"
  type        = string
  default     = "16.6"
}

variable "aurora_postgres_instance_type" {
  description = "Sirsi's (a.k.a Organisation) RDS instance type"
  type        = string
  default     = "db.r5.large"
}

variable "aurora_postgres_instance_type_ev" {
  description = "Entity Verification's RDS instance type"
  type        = string
  default     = "db.r5.large"
}

variable "aurora_postgres_provisioned_instance_count_ev" {
  description = "Number of provisioned (non-serverless) instances to keep for the EV Postgres cluster"
  type        = number
  default     = 2
}

variable "aurora_postgres_provisioned_instance_count_find_a_tender" {
  description = "Number of provisioned (non-serverless) instances to keep for the Find-a-Tender Postgres cluster"
  type        = number
  default     = 2
}

variable "aurora_postgres_provisioned_instance_count_sirsi" {
  description = "Number of provisioned (non-serverless) instances to keep for the SIRSI Postgres cluster"
  type        = number
  default     = 2
}

variable "aurora_postgres_serverless_enabled_ev" {
  description = "Enable Aurora Serverless v2 for the EV Postgres cluster"
  type        = bool
  default     = false
}

variable "aurora_postgres_serverless_enabled_find_a_tender" {
  description = "Enable Aurora Serverless v2 for the Find-a-Tender Postgres cluster"
  type        = bool
  default     = false
}

variable "aurora_postgres_serverless_enabled_sirsi" {
  description = "Enable Aurora Serverless v2 for the SIRSI Postgres cluster"
  type        = bool
  default     = false
}

variable "aurora_postgres_serverless_instance_count_ev" {
  description = "Number of serverless instances to add for EV Postgres cluster (alongside provisioned during migration)"
  type        = number
  default     = 0
}

variable "aurora_postgres_serverless_instance_count_find_a_tender" {
  description = "Number of serverless instances to add for Find-a-Tender Postgres cluster (alongside provisioned during migration)"
  type        = number
  default     = 0
}

variable "aurora_postgres_serverless_instance_count_sirsi" {
  description = "Number of serverless instances to add for SIRSI Postgres cluster (alongside provisioned during migration)"
  type        = number
  default     = 0
}

variable "aurora_postgres_serverless_max_acu_ev" {
  description = "Aurora Serverless v2 maximum ACU for the EV Postgres cluster"
  type        = number
  default     = null
}

variable "aurora_postgres_serverless_max_acu_find_a_tender" {
  description = "Aurora Serverless v2 maximum ACU for the Find-a-Tender Postgres cluster"
  type        = number
  default     = null
}

variable "aurora_postgres_serverless_max_acu_sirsi" {
  description = "Aurora Serverless v2 maximum ACU for the SIRSI Postgres cluster"
  type        = number
  default     = null
}

variable "aurora_postgres_serverless_min_acu_ev" {
  description = "Aurora Serverless v2 minimum ACU for the EV Postgres cluster"
  type        = number
  default     = null
}

variable "aurora_postgres_serverless_min_acu_find_a_tender" {
  description = "Aurora Serverless v2 minimum ACU for the Find-a-Tender Postgres cluster"
  type        = number
  default     = null
}

variable "aurora_postgres_serverless_min_acu_sirsi" {
  description = "Aurora Serverless v2 minimum ACU for the SIRSI Postgres cluster"
  type        = number
  default     = null
}

variable "db_mysql_sg_id" {
  description = "MySQL DB security group ID"
  type        = string
}

variable "db_postgres_sg_id" {
  description = "Postgres DB security group ID"
  type        = string
}

variable "ec2_sg_id" {
  description = "EC2 instance for DB migration security group ID"
  type        = string
}

variable "environment" {
  description = "The environment we are provisioning, i.e. test, do not mistake this with the AWS account"
  type        = string
}

variable "ev_restore_from_snapshot" {
  description = "Whether EV Aurora Postgres should be restored from a snapshot"
  type        = bool
  default     = false
}

variable "ev_snapshot_identifier" {
  description = "Optional snapshot identifier/ARN to restore EV Aurora cluster from"
  type        = string
  default     = null
}

variable "fts_apply_master_password" {
  description = "When restoring from snapshot, apply the generated master password after restore"
  type        = bool
  default     = false
}

variable "fts_restore_from_snapshot" {
  description = "Whether FTS Aurora should be restored from a snapshot (staging only)"
  type        = bool
  default     = false
}

variable "fts_snapshot_identifier" {
  description = "Optional snapshot identifier/ARN to restore FTS Aurora cluster from"
  type        = string
  default     = null
}

variable "import_data_disk_enabled" {
  description = "Whether to provision the EBS data disk used by the legacy FTS DB import EC2 instance."
  type        = bool
  default     = false
}

variable "is_production" {
  description = "Indicates whether the target account is configured with production-level settings"
  type        = bool
}

variable "postgres_instance_type" {
  description = "RDS instance type for individual environments"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "product" {
  description = "product's common attributes"
  type = object({
    name               = string
    resource_name      = string
    public_hosted_zone = string
  })
}

variable "public_hosted_zone_id" {
  description = "ID of the public hosted zone"
  type        = string
}

variable "public_subnet_ids" { # @TODO (ABN) burn me once migration is done
  description = "List of public subnet IDs while migrating using dumpfile"
  type        = list(string)
  default     = []
}

variable "role_db_import_arn" {
  description = "The ARN for the IAM role to be used as instance profile for dp-import boxes (EC2)."
  type        = string
}

variable "role_db_import_name" {
  description = "Name the IAM role to be used as instance profile for dp-import boxes (EC2)."
  type        = string
}

variable "role_rds_backup_arn" {
  description = "The ARN for the IAM role that permits users to access to S3 buckets holding dump files."
  type        = string
}

variable "role_rds_cloudwatch_arn" {
  description = "The ARN for the IAM role that permits RDS to send data to CloudWatch. Required in production accounts where enhanced monitoring is enabled"
  type        = string
  default     = ""
}

variable "role_terraform_arn" {
  description = "Terraform IAM role ARN"
  type        = string
}

variable "sirsi_restore_from_snapshot" {
  description = "Whether Sirsi Aurora Postgres should be restored from a snapshot"
  type        = bool
  default     = false
}

variable "sirsi_snapshot_identifier" {
  description = "Optional snapshot identifier/ARN to restore Sirsi Aurora cluster from"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to all resources in this module"
  type        = map(string)
}
