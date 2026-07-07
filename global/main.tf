# Account-global root: resources shared by every environment. Owns the public
# DNS zone and the GitHub Actions OIDC CI deploy roles (one per environment,
# all trusting a single shared OIDC provider).

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project = var.name_prefix
      env     = "global"
      owner   = "deplyra"
    }
  }
}

# Public hosted zone for the project domain.
# NOTE: after apply, copy the delegation NS records (see route53_name_servers
# output) into your domain registrar so the registrar delegates the domain to
# this zone. DNS will not resolve until that delegation is in place.
resource "aws_route53_zone" "this" {
  count = var.create_route53_zone ? 1 : 0

  name    = var.domain_name
  comment = "${var.name_prefix} public hosted zone (managed by aws-production-reference/global)"

  tags = merge(var.tags, { Name = var.domain_name })
}

# ---------------------------------------------------------------------------
# GitHub Actions OIDC CI deploy roles, one per environment.
#
# All three roles trust a SINGLE shared OIDC provider: ci_dev creates it and
# ci_staging / ci_prod reuse it via module.ci_dev.oidc_provider_arn (an account
# may only have one GitHub Actions OIDC provider).
#
# Each environment role is gated on a different set of git refs:
#   dev     -> refs/heads/develop
#   staging -> refs/heads/main
#   prod    -> refs/tags/v*
#
# NOTE: PowerUserAccess is a permissive reference default so the example works
# end to end. For real use, replace it with a least-privilege policy scoped to
# exactly what each environment's deploy needs.
# ---------------------------------------------------------------------------

module "ci_dev" {
  source = "github.com/deplyra/terraform-modules//modules/github-oidc?ref=v1.0.0"

  create_oidc_provider = true

  github_org           = var.github_org
  github_repositories  = [var.github_repository]
  allowed_refs         = ["refs/heads/develop"]
  role_name            = "${var.name_prefix}-ci-dev"
  managed_policy_arns  = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  max_session_duration = 3600

  tags = merge(var.tags, { environment = "dev" })
}

module "ci_staging" {
  source = "github.com/deplyra/terraform-modules//modules/github-oidc?ref=v1.0.0"

  create_oidc_provider = false
  oidc_provider_arn    = module.ci_dev.oidc_provider_arn

  github_org           = var.github_org
  github_repositories  = [var.github_repository]
  allowed_refs         = ["refs/heads/main"]
  role_name            = "${var.name_prefix}-ci-staging"
  managed_policy_arns  = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  max_session_duration = 3600

  tags = merge(var.tags, { environment = "staging" })
}

module "ci_prod" {
  source = "github.com/deplyra/terraform-modules//modules/github-oidc?ref=v1.0.0"

  create_oidc_provider = false
  oidc_provider_arn    = module.ci_dev.oidc_provider_arn

  github_org           = var.github_org
  github_repositories  = [var.github_repository]
  allowed_refs         = ["refs/tags/v*"]
  role_name            = "${var.name_prefix}-ci-prod"
  managed_policy_arns  = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  max_session_duration = 3600

  tags = merge(var.tags, { environment = "prod" })
}
