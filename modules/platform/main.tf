# Three-tier platform: composes the reusable deplyra/terraform-modules building
# blocks into a single environment stack. All building blocks are pinned to the
# v1.0.0 tag (Terraform requires a literal module source, so the ref is hard-coded).
#
#   web tier   -> S3 + CloudFront (module.frontend)
#   app tier   -> EKS + managed nodes (module.eks)
#   data tier  -> RDS PostgreSQL   (module.database)
#   network    -> VPC              (module.network)

locals {
  name = "${var.name_prefix}-${var.environment}"

  tags = merge(var.tags, {
    project = var.name_prefix
    env     = var.environment
    owner   = "deplyra"
  })
}

# ---- Network ----------------------------------------------------------------
module "network" {
  source = "github.com/deplyra/terraform-modules//modules/vpc?ref=v1.0.0"

  name               = local.name
  cidr_block         = var.vpc_cidr
  availability_zones = var.availability_zones
  single_nat_gateway = var.single_nat_gateway

  tags = local.tags
}

# ---- App tier: EKS ----------------------------------------------------------
module "eks" {
  source = "github.com/deplyra/terraform-modules//modules/eks?ref=v1.0.0"

  name               = local.name
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.network.vpc_id
  subnet_ids = module.network.private_subnet_ids

  node_instance_types = var.node_instance_types
  node_capacity_type  = var.node_capacity_type
  node_min_size       = var.node_min_size
  node_desired_size   = var.node_desired_size
  node_max_size       = var.node_max_size

  endpoint_public_access = true
  public_access_cidrs    = var.eks_public_access_cidrs

  tags = local.tags
}

# ---- Data tier: RDS PostgreSQL ---------------------------------------------
module "database" {
  source = "github.com/deplyra/terraform-modules//modules/rds-postgres?ref=v1.0.0"

  name       = local.name
  vpc_id     = module.network.vpc_id
  subnet_ids = module.network.private_subnet_ids

  engine_version = var.rds_engine_version
  instance_class = var.rds_instance_class

  allocated_storage   = var.rds_allocated_storage
  multi_az            = var.rds_multi_az
  deletion_protection = var.rds_deletion_protection
  db_name             = var.database_name

  # Only the EKS worker nodes (via the cluster security group) may reach the DB.
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  tags = local.tags
}

# ---- Web tier: S3 + CloudFront static frontend -----------------------------
module "frontend" {
  source = "github.com/deplyra/terraform-modules//modules/s3-static-site?ref=v1.0.0"

  name        = "${local.name}-web"
  bucket_name = var.frontend_bucket_name

  tags = local.tags
}
