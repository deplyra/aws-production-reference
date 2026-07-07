# Variable schema for the account-global root. These resources are shared
# across every environment (dev/staging/prod), so they live outside the
# per-environment roots under ../envs.

variable "region" {
  description = "AWS region for account-global resources (Route53 is global, but the provider still needs a region)."
  type        = string
  default     = "eu-west-1"
}

variable "name_prefix" {
  description = "Project/name prefix for all resources."
  type        = string
  default     = "deplyra"
}

variable "github_org" {
  description = "GitHub organisation (or user) that owns the CI repository allowed to assume the deploy roles."
  type        = string
  default     = "deplyra"

  validation {
    condition     = length(var.github_org) > 0 && !can(regex("/", var.github_org))
    error_message = "github_org must be a non-empty org/user name and must not contain a slash."
  }
}

variable "github_repository" {
  description = "Repository name (without the org prefix) whose GitHub Actions workflows may assume the CI deploy roles."
  type        = string
  default     = "aws-production-reference"

  validation {
    condition     = length(var.github_repository) > 0 && !can(regex("/", var.github_repository))
    error_message = "github_repository must be the repo name only and must not contain a slash."
  }
}

variable "domain_name" {
  description = "Public DNS domain to host in Route53 (e.g. deplyra.example.com). The registrar's NS records must be delegated to this zone."
  type        = string

  validation {
    condition     = can(regex("^(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\\.)+[a-zA-Z]{2,}$", var.domain_name))
    error_message = "domain_name must be a valid fully-qualified DNS name (e.g. example.com or sub.example.com)."
  }
}

variable "create_route53_zone" {
  description = "Whether to create the Route53 public hosted zone. Set false if the zone is managed elsewhere."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Extra tags merged onto every resource."
  type        = map(string)
  default     = {}
}
