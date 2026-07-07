variable "region" {
  description = "AWS region for the state bucket and lock table."
  type        = string
  default     = "eu-west-1"
}

variable "state_bucket_name" {
  description = "Globally-unique name for the S3 remote-state bucket. Must match the bucket referenced in each env backend.tf."
  type        = string
  default     = "deplyra-tfstate-eu-west-1"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "state_bucket_name must be a valid S3 bucket name (3-63 chars, lowercase)."
  }
}

variable "lock_table_name" {
  description = "Name for the DynamoDB state-lock table. Must match the dynamodb_table in each env backend.tf."
  type        = string
  default     = "deplyra-tfstate-lock"
}

variable "tags" {
  description = "Tags applied to all bootstrap resources."
  type        = map(string)
  default = {
    project = "deplyra"
    env     = "global"
    owner   = "deplyra"
  }
}
