# ---- dev: cost-optimised, single-AZ, small ----
region             = "eu-west-1"
name_prefix        = "deplyra"
vpc_cidr           = "10.10.0.0/16"
availability_zones = ["eu-west-1a", "eu-west-1b"]

# Cost: one shared NAT gateway.
single_nat_gateway = true

# Compute: small SPOT nodes, scale to zero-ish.
kubernetes_version  = "1.30"
node_instance_types = ["t3.medium"]
node_capacity_type  = "SPOT"
node_min_size       = 1
node_desired_size   = 2
node_max_size       = 3

# Lock this down to your office/CI CIDRs for anything real.
eks_public_access_cidrs = ["0.0.0.0/0"]

# Data: smallest instance, single-AZ, no deletion protection (it's a sandbox).
rds_engine_version      = "16.4"
rds_instance_class      = "db.t3.micro"
rds_allocated_storage   = 20
rds_multi_az            = false
rds_deletion_protection = false
database_name           = "appdb"
