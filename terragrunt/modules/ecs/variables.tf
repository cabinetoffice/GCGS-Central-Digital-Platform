variable "account_ids" {
  description = "Map of all accounts and their IDs"
  type        = map(string)
}

variable "alb_internal_sg_id" {
  description = "Internal application load-balancer security group ID"
  type        = string
}

variable "alb_sg_id" {
  description = "Application load-balancer security group ID"
  type        = string
}

variable "cfs_extra_domains" {
  description = "Optional list of additional host headers to be added for CFS service"
  type        = list(string)
  default     = []
}

variable "cfs_extra_host_headers" {
  description = "Optional list of additional host headers to be added for CFS service"
  type        = list(string)
  default     = []
}

variable "cloudfront_downloads_enabled" {
  description = "Whether to provision CloudFront distributions in front of the FTS/CFS download buckets"
  type        = bool
  default     = false
}

variable "cloudfront_realtime_logs_role_arn" {
  description = "IAM role ARN used by CloudFront real-time logs to write to Kinesis"
  type        = string
  default     = null
}

variable "commercial_tools_session_timeout" {
  description = "Session timeout in minutes"
  type        = string
  default     = 30
}

variable "db_cfs_cluster_address" {
  description = "CFS DB address"
  type        = string
}

variable "db_cfs_cluster_name" {
  description = "CFS DB name"
  type        = string
}

variable "db_cfs_proxy_endpoint" {
  description = "CFS RDS Proxy endpoint (if provisioned)"
  type        = string
  default     = null
}

variable "db_ev_cluster_address" {
  description = "Entity Verification DB address"
  type        = string
}

variable "db_ev_cluster_credentials_arn" {
  description = "ARN of the secret holding Entity Verification DB credentials"
  type        = string
}

variable "db_ev_cluster_credentials_kms_key_id" {
  description = "Key ID of the KMS used to encrypt Entity Verification secrets"
  type        = string
}

variable "db_ev_cluster_name" {
  description = "Entity Verification DB name"
  type        = string
}

variable "db_find_a_tender_cluster_address" {
  description = "Find A Tender DB address"
  type        = string
}

variable "db_find_a_tender_cluster_credentials_arn" {
  description = "ARN of the secret holding Find A Tender DB credentials"
  type        = string
}

variable "db_find_a_tender_cluster_credentials_kms_key_id" {
  description = "Key ID of the KMS used to encrypt Find A Tender secrets"
  type        = string
}

variable "db_find_a_tender_cluster_name" {
  description = "Find A Tender DB name"
  type        = string
}

variable "db_fts_cluster_address" {
  description = "FTS DB address"
  type        = string
}

variable "db_fts_cluster_credentials_arn" {
  description = "ARN of the secret holding FTS DB credentials"
  type        = string
}

variable "db_fts_cluster_name" {
  description = "FTS DB name"
  type        = string
}

variable "db_fts_proxy_endpoint" {
  description = "FTS RDS Proxy endpoint (if provisioned)"
  type        = string
  default     = null
}

variable "db_mysql_sg_id" {
  description = "Postgres DB security group ID"
  type        = string
}

variable "db_postgres_sg_id" {
  description = "Postgres DB security group ID"
  type        = string
}

variable "db_sirsi_cluster_address" {
  description = "Sirsi DB address"
  type        = string
}

variable "db_sirsi_cluster_credentials_arn" {
  description = "ARN of the secret holding Sirsi DB credentials"
  type        = string
}

variable "db_sirsi_cluster_credentials_kms_key_id" {
  description = "Key ID of the KMS used to encrypt Sirsi secrets"
  type        = string
}

variable "db_sirsi_cluster_name" {
  description = "Sirsi DB name"
  type        = string
}

variable "ecs_sg_id" {
  description = "ECS security group ID"
  type        = string
}

variable "environment" {
  description = "The environment we are provisioning"
  type        = string
}

variable "fts_clamav_enabled" {
  description = "When true, fts-app scans uploaded files with the shared clamav-rest tools service (ClamAv__Enabled)"
  type        = bool
  default     = false
}

variable "fts_extra_domains" {
  description = "Optional list of additional host headers to be added for FTS service"
  type        = list(string)
  default     = []
}

variable "fts_extra_host_headers" {
  description = "Optional list of additional host headers to be added for FTS service"
  type        = list(string)
  default     = []
}

variable "internal_hosted_zone_id" {
  description = "ID of the internal hosted zone"
  type        = string
}

variable "is_production" {
  description = "Indicates whether the target account is configured with production-level settings"
  type        = bool
}

variable "manage_alb_ecs_sg_rules" {
  description = "Whether to manage ALB <-> ECS security group rules for shared service ports"
  type        = bool
  default     = true
}

variable "ocds_exports_prefix" {
  description = "S3 prefix for exported documents. External consumers are restricted to this prefix."
  type        = string
  default     = "exports/"

  validation {
    condition     = can(regex("/$", var.ocds_exports_prefix))
    error_message = "ocds_exports_prefix must end with a trailing slash, e.g. exports/"
  }
}

variable "unity_catalog_assume_role_principal_arn" {
  description = "Optional AWS principal role ARN (e.g. Databricks Unity Catalog role) allowed to assume the OCDS exports reader role via sts:AssumeRole."
  type        = string
  default     = null
}

variable "unity_catalog_assume_role_external_id" {
  description = "Optional sts:ExternalId required when unity_catalog_assume_role_principal_arn assumes the OCDS exports reader role."
  type        = string
  default     = null

  validation {
    condition = (
      (var.unity_catalog_assume_role_principal_arn == null && var.unity_catalog_assume_role_external_id == null) ||
      (var.unity_catalog_assume_role_principal_arn != null && var.unity_catalog_assume_role_external_id != null)
    )
    error_message = "unity_catalog_assume_role_principal_arn and unity_catalog_assume_role_external_id must be set together (both null or both non-null)."
  }
}

variable "onelogin_logout_notification_urls" {
  description = "A list of URLs that the organisation app will call to notify other services of a logout event"
  type        = list(string)
}

variable "opensearch_domain_arn" {
  description = "OpenSearch Domain ARN"
  type        = string
}

variable "opensearch_endpoint" {
  description = "OpenSearch RUL"
  type        = string
}

variable "pinned_service_version_cfs" {
  description = "The CFS service version for the this environment."
  type        = string
  default     = null
}

variable "pinned_service_version_fts" {
  description = "The FTS service version for the this environment."
  type        = string
  default     = null
}

variable "pinned_service_version_sirsi" {
  description = "The service version for the this environment. If null, latest version from Orchestration will be used"
  type        = string
  default     = null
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

variable "public_domain" {
  description = "The public fully qualified domain name (FQDN)"
  type        = string
}

variable "public_hosted_zone_cfs_id" {
  description = "ID of the CFS public hosted zone"
  type        = string
}

variable "public_hosted_zone_fts_id" {
  description = "ID of the FTS public hosted zone"
  type        = string
}

variable "public_hosted_zone_id" {
  description = "ID of the public hosted zone"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs"
  type        = list(string)
}

variable "queue_av_scanner_arn" {
  description = "ARN of the AV Scanner's SQS queue"
  type        = string
}

variable "queue_av_scanner_url" {
  description = "ARN of the AV Scanner's SQS queue"
  type        = string
}

variable "queue_entity_verification_arn" {
  description = "ARN of the Entity Verification's SQS queue"
  type        = string
}

variable "queue_entity_verification_url" {
  description = "URL of the Entity Verification's SQS queue"
  type        = string
}

variable "queue_fts_notice_publish_arn" {
  description = "ARN of the FTS notice publish SQS queue"
  type        = string
}

variable "queue_fts_notice_publish_dotnet_arn" {
  description = "ARN of the FTS notice publish dotnet SQS queue"
  type        = string
}

variable "queue_fts_notice_publish_dotnet_url" {
  description = "URL of the FTS notice publish dotnet SQS queue"
  type        = string
}

variable "queue_fts_notice_publish_url" {
  description = "URL of the FTS notice publish SQS queue"
  type        = string
}

variable "queue_fts_notice_render_arn" {
  description = "ARN of the FTS notice render SQS queue"
  type        = string
}

variable "queue_fts_notice_render_dlq_url" {
  description = "URL of the FTS notice render SQS dead-letter queue"
  type        = string
}

variable "queue_fts_notice_render_url" {
  description = "URL of the FTS notice render SQS queue"
  type        = string
}

variable "queue_fts_procurement_transfer_arn" {
  description = "ARN of the FTS procurement transfer SQS queue"
  type        = string
}

variable "queue_fts_procurement_transfer_url" {
  description = "URL of the FTS procurement transfer SQS queue"
  type        = string
}

variable "queue_ocds_export_arn" {
  description = "ARN of the OCDS export SQS queue"
  type        = string
}

variable "queue_ocds_export_url" {
  description = "URL of the OCDS export SQS queue"
  type        = string
}

variable "queue_organisation_arn" {
  description = "ARN of the Organisation's SQS queue"
  type        = string
}

variable "queue_organisation_url" {
  description = "URL of the Organisation's outbound SQS queue"
  type        = string
}

variable "queue_user_management_arn" {
  description = "ARN of the User Management's SQS queue"
  type        = string
}

variable "queue_user_management_url" {
  description = "URL of the User Management's outbound SQS queue"
  type        = string
}

variable "redis_auth_token_arn" {
  description = "The ARN of the Secrets Manager secret storing the Redis authentication token."
  type        = string
}

variable "redis_port" {
  description = "The port number used to connect to the ElastiCache Redis cluster."
  type        = number
}

variable "redis_primary_endpoint" {
  description = "The primary endpoint address of the ElastiCache Redis replication group."
  type        = string
}

variable "redis_sg_id" {
  description = "ElastiCache Redis security group ID"
  type        = string
}

variable "role_cloudwatch_events_arn" {
  description = "ARN of the IAM role used by CloudWatch Events"
  type        = string
}

variable "role_cloudwatch_events_name" {
  description = "Name of the IAM role used by CloudWatch Events"
  type        = string
}

variable "role_ecs_task_arn" {
  description = "Task IAM role ARN"
  type        = string
}

variable "role_ecs_task_exec_arn" {
  description = "Task execution IAM role ARN"
  type        = string
}

variable "role_ecs_task_exec_name" {
  description = "Task execution IAM role name"
  type        = string
}

variable "role_ecs_task_name" {
  description = "Task IAM role Name"
  type        = string
}

variable "role_filestash_task_arn" {
  description = "Optional Filestash dedicated task role ARN (development only)"
  type        = string
  default     = null
}

variable "role_service_deployer_step_function_arn" {
  description = "ARN of the IAM role used by the Service Deployer Step Function"
  type        = string
}

variable "role_service_deployer_step_function_name" {
  description = "Name of the IAM role used by the Service Deployer Step Function"
  type        = string
}

variable "role_terraform_arn" {
  description = "Terraform IAM role ARN"
  type        = string
}

variable "service_configs" {
  description = "Map of service configuration metadata"
  type = map(object({
    cluster           = string
    cpu               = number
    desired_count     = number
    listener_priority = optional(number)
    memory            = number
    name              = string
    port              = optional(number)
    type              = string
  }))
}

variable "ses_configuration_set_arn" {
  description = "ARN of the SES Configuration set"
  type        = string
}

variable "ses_configuration_set_name" {
  description = "Name of the SES Configuration set"
  type        = string
}

variable "tags" {
  description = "Tags to apply to all resources in this module"
  type        = map(string)
}

variable "use_internal_issuer" {
  description = "Whether to use internal authority URL as token issuer (null defaults to environment-based behavior)"
  type        = bool
  default     = null
}

variable "use_internal_service_urls" {
  description = "Whether to use internal service URLs for service-to-service calls (null defaults to environment-based behavior)"
  type        = bool
  default     = null
}

variable "use_rds_proxy" {
  description = "When true, use the RDS Proxy endpoints (if provided) instead of direct RDS cluster endpoints"
  type        = bool
  default     = false
}

variable "use_rds_proxy_cfs" {
  description = "Optional override for CFS DB connectivity: when set, takes precedence over use_rds_proxy"
  type        = bool
  default     = null
}

variable "use_rds_proxy_fts" {
  description = "Optional override for FTS DB connectivity: when set, takes precedence over use_rds_proxy"
  type        = bool
  default     = null
}

variable "user_pool_arn" {
  type = string
}

variable "user_pool_cfs_arn" {
  type = string
}

variable "user_pool_cfs_client_id" {
  type = string
}

variable "user_pool_cfs_domain" {
  type = string
}

variable "user_pool_client_id" {
  type = string
}

variable "user_pool_commercial_tools_client_id" {
  type = string
}

variable "user_pool_domain" {
  type = string
}

variable "user_pool_fts_arn" {
  type = string
}

variable "user_pool_fts_client_id" {
  type = string
}

variable "user_pool_fts_domain" {
  type = string
}

variable "user_pool_fts_healthcheck_arn" {
  type = string
}

variable "user_pool_fts_healthcheck_client_id" {
  type = string
}

variable "user_pool_fts_healthcheck_domain" {
  type = string
}

variable "user_pool_pcr2015_arn" {
  type = string
}

variable "user_pool_pcr2015_client_id" {
  type = string
}

variable "user_pool_pcr2015_domain" {
  type = string
}

variable "user_pool_user_management_client_id" {
  type = string
}

variable "vpc_cider" {
  description = "VPC's IPv4 CIDR"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "vpce_ecr_api_sg_id" {
  description = "Security group ID of the ECR API VPC endpoint"
  type        = string
}

variable "vpce_ecr_dkr_sg_id" {
  description = "Security group ID of ECR Docker VPC endpoint"
  type        = string
}

variable "vpce_logs_sg_id" {
  description = "Security group ID of Logs VPC endpoint"
  type        = string
}

variable "vpce_s3_prefix_list_id" {
  description = "Prefix list ids or S3 VPC endpoint"
  type        = string
}

variable "vpce_secretsmanager_sg_id" {
  description = "Security group ID of the Secrets Manager VPC endpoint"
  type        = string
}

variable "waf_acl_arn" {
  description = "WAF ACL ARN to be associated with the ALB"
  type        = string
}

variable "waf_acl_fts_arn" {
  description = "FTS services WAF ACL ARN to be associated with their ALB in isolation"
  type        = string
}

variable "waf_acl_php_arn" {
  description = "Special services WAF ACL ARN to be associated with their ALB in isolation"
  type        = string
}
