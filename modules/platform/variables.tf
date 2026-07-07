variable "name_prefix" {
  description = "Short project/name prefix for all resources (e.g. \"deplyra\")."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,20}$", var.name_prefix))
    error_message = "name_prefix must be 2-21 lowercase alphanumeric/hyphen characters."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod). Used in naming and tagging."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of dev, staging, prod."
  }
}

# NOTE: the terraform-modules building blocks are pinned to a git tag directly in
# each module `source` below (Terraform requires a literal source string — it
# cannot be a variable). Bump the ref in main.tf to adopt a new modules release.

# ---- Networking -------------------------------------------------------------
variable "vpc_cidr" {
  description = "CIDR block for the environment VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR."
  }
}

variable "availability_zones" {
  description = "Availability zones to spread the network and workloads across."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Provide at least two availability zones for a resilient layout."
  }
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cost-optimised) instead of one per AZ (HA). Set false for production."
  type        = bool
  default     = false
}

# ---- Compute tier (EKS) -----------------------------------------------------
variable "kubernetes_version" {
  description = "EKS control plane Kubernetes version."
  type        = string
  default     = "1.30"
}

variable "node_instance_types" {
  description = "EC2 instance types for the EKS managed node group."
  type        = list(string)
  default     = ["t3.large"]
}

variable "node_capacity_type" {
  description = "EKS node capacity type: ON_DEMAND or SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  description = "Minimum worker nodes."
  type        = number
  default     = 2
}

variable "node_desired_size" {
  description = "Desired worker nodes."
  type        = number
  default     = 3
}

variable "node_max_size" {
  description = "Maximum worker nodes."
  type        = number
  default     = 6
}

variable "eks_public_access_cidrs" {
  description = "CIDRs allowed to reach the EKS public API endpoint. Restrict to office/CI ranges in production."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---- Data tier (RDS PostgreSQL) --------------------------------------------
variable "rds_engine_version" {
  description = "PostgreSQL engine version."
  type        = string
  default     = "16.4"
}

variable "rds_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t3.small"
}

variable "rds_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
  default     = 20
}

variable "rds_multi_az" {
  description = "Deploy RDS across multiple AZs (HA). Set true for production."
  type        = bool
  default     = false
}

variable "rds_deletion_protection" {
  description = "Protect the RDS instance from deletion. Set true for production."
  type        = bool
  default     = false
}

variable "database_name" {
  description = "Initial PostgreSQL database name for the demo application."
  type        = string
  default     = "appdb"
}

# ---- Web tier (S3 + CloudFront) --------------------------------------------
variable "frontend_bucket_name" {
  description = "Optional explicit S3 bucket name for the static frontend. Defaults to a derived name."
  type        = string
  default     = null
}

variable "tags" {
  description = "Base tags merged onto every resource."
  type        = map(string)
  default     = {}
}
