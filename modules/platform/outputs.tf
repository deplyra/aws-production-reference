# ---- Network ----------------------------------------------------------------
output "vpc_id" {
  description = "VPC ID for this environment."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

# ---- App tier ---------------------------------------------------------------
output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "cluster_oidc_provider_arn" {
  description = "IRSA OIDC provider ARN for service-account roles."
  value       = module.eks.oidc_provider_arn
}

# ---- Data tier --------------------------------------------------------------
output "database_endpoint" {
  description = "RDS PostgreSQL endpoint (host:port)."
  value       = module.database.db_instance_endpoint
}

output "database_secret_arn" {
  description = "Secrets Manager ARN holding the RDS master credentials."
  value       = module.database.master_user_secret_arn
}

output "database_security_group_id" {
  description = "Security group protecting the RDS instance."
  value       = module.database.security_group_id
}

# ---- Web tier ---------------------------------------------------------------
output "frontend_bucket" {
  description = "S3 bucket backing the static frontend."
  value       = module.frontend.bucket_id
}

output "frontend_cloudfront_domain" {
  description = "CloudFront domain name serving the static frontend."
  value       = module.frontend.distribution_domain_name
}
