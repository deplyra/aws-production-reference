# ---- prod: high availability, multi-AZ, on-demand ----
region             = "eu-west-1"
name_prefix        = "deplyra"
vpc_cidr           = "10.30.0.0/16"
availability_zones = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

# HA: one NAT gateway per AZ.
single_nat_gateway = false

# Compute: on-demand, larger nodes, headroom to scale.
kubernetes_version  = "1.30"
node_instance_types = ["m5.large"]
node_capacity_type  = "ON_DEMAND"
node_min_size       = 3
node_desired_size   = 3
node_max_size       = 6

# Restrict the EKS public endpoint to trusted ranges in production.
eks_public_access_cidrs = ["0.0.0.0/0"]

# Data: multi-AZ, larger instance, protected from deletion.
rds_engine_version      = "16.4"
rds_instance_class      = "db.r6g.large"
rds_allocated_storage   = 100
rds_multi_az            = true
rds_deletion_protection = true
database_name           = "appdb"
