# Shared variable schema. Every env root (dev/staging/prod) declares the same
# variables; only terraform.tfvars and backend.tf differ between environments.

variable "region" {
  description = "AWS region for this environment."
  type        = string
  default     = "eu-west-1"
}

variable "name_prefix" {
  description = "Project/name prefix for all resources."
  type        = string
  default     = "deplyra"
}

variable "vpc_cidr" {
  description = "CIDR block for the environment VPC."
  type        = string
}

variable "availability_zones" {
  description = "Availability zones to spread the network and workloads across."
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cost) vs one per AZ (HA)."
  type        = bool
}

variable "kubernetes_version" {
  description = "EKS control plane Kubernetes version."
  type        = string
}

variable "node_instance_types" {
  description = "EC2 instance types for the EKS managed node group."
  type        = list(string)
}

variable "node_capacity_type" {
  description = "EKS node capacity type: ON_DEMAND or SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  description = "Minimum worker nodes."
  type        = number
}

variable "node_desired_size" {
  description = "Desired worker nodes."
  type        = number
}

variable "node_max_size" {
  description = "Maximum worker nodes."
  type        = number
}

variable "eks_public_access_cidrs" {
  description = "CIDRs allowed to reach the EKS public API endpoint."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "rds_engine_version" {
  description = "PostgreSQL engine version."
  type        = string
  default     = "16.4"
}

variable "rds_instance_class" {
  description = "RDS instance class."
  type        = string
}

variable "rds_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
}

variable "rds_multi_az" {
  description = "Deploy RDS across multiple AZs (HA)."
  type        = bool
}

variable "rds_deletion_protection" {
  description = "Protect the RDS instance from deletion."
  type        = bool
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "appdb"
}

variable "frontend_bucket_name" {
  description = "Optional explicit S3 bucket name for the static frontend."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags merged onto every resource."
  type        = map(string)
  default     = {}
}
