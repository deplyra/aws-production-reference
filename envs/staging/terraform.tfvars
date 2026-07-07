# ---- staging: prod-like but smaller; validates HA wiring cheaply ----
region             = "eu-west-1"
name_prefix        = "deplyra"
vpc_cidr           = "10.20.0.0/16"
availability_zones = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

# One NAT per AZ to mirror prod topology.
single_nat_gateway = false

kubernetes_version  = "1.30"
node_instance_types = ["t3.large"]
node_capacity_type  = "ON_DEMAND"
node_min_size       = 2
node_desired_size   = 2
node_max_size       = 4

eks_public_access_cidrs = ["0.0.0.0/0"]

rds_engine_version      = "16.4"
rds_instance_class      = "db.t3.medium"
rds_allocated_storage   = 50
rds_multi_az            = false
rds_deletion_protection = true
database_name           = "appdb"
