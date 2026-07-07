output "route53_zone_id" {
  description = "ID of the Route53 public hosted zone, or null when create_route53_zone = false."
  value       = try(aws_route53_zone.this[0].zone_id, null)
}

output "route53_name_servers" {
  description = "Authoritative name servers for the hosted zone. Delegate the domain to these at your registrar. Empty when the zone is not created here."
  value       = try(aws_route53_zone.this[0].name_servers, [])
}

output "oidc_provider_arn" {
  description = "ARN of the shared GitHub Actions OIDC provider that all CI deploy roles trust."
  value       = module.ci_dev.oidc_provider_arn
}

output "ci_role_arns" {
  description = "IAM role ARNs that GitHub Actions assumes per environment, keyed by environment name."
  value = {
    dev     = module.ci_dev.role_arn
    staging = module.ci_staging.role_arn
    prod    = module.ci_prod.role_arn
  }
}
