# Bootstrap uses LOCAL state on purpose: it creates the remote-state backend that
# every other root then uses, so it cannot depend on that backend existing yet.
# Keep the generated terraform.tfstate safe (it is small and rarely changes).
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }
}
