output "vpc_id" {
  description = "VPC ID."
  value       = module.platform.vpc_id
}

output "cluster_name" {
  description = "EKS cluster name (use with: aws eks update-kubeconfig)."
  value       = module.platform.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API server endpoint."
  value       = module.platform.cluster_endpoint
}

output "database_endpoint" {
  description = "RDS PostgreSQL endpoint."
  value       = module.platform.database_endpoint
}

output "database_secret_arn" {
  description = "Secrets Manager ARN with the RDS master credentials."
  value       = module.platform.database_secret_arn
}

output "frontend_cloudfront_domain" {
  description = "CloudFront domain serving the static frontend."
  value       = module.platform.frontend_cloudfront_domain
}
