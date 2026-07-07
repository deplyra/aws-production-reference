# Thin env root: configure the provider and delegate to the shared platform
# module. All environment-specific values come from terraform.tfvars.

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project = var.name_prefix
      env     = local.environment
      owner   = "deplyra"
    }
  }
}

locals {
  environment = "staging"
}

module "platform" {
  source = "../../modules/platform"

  name_prefix = var.name_prefix
  environment = local.environment

  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
  single_nat_gateway = var.single_nat_gateway

  kubernetes_version      = var.kubernetes_version
  node_instance_types     = var.node_instance_types
  node_capacity_type      = var.node_capacity_type
  node_min_size           = var.node_min_size
  node_desired_size       = var.node_desired_size
  node_max_size           = var.node_max_size
  eks_public_access_cidrs = var.eks_public_access_cidrs

  rds_engine_version      = var.rds_engine_version
  rds_instance_class      = var.rds_instance_class
  rds_allocated_storage   = var.rds_allocated_storage
  rds_multi_az            = var.rds_multi_az
  rds_deletion_protection = var.rds_deletion_protection
  database_name           = var.database_name

  frontend_bucket_name = var.frontend_bucket_name

  tags = var.tags
}
