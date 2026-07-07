# Remote state for account-global infrastructure. The bucket + lock table are
# created once by ../bootstrap. Initialise with:  terraform init
# (CI uses -backend=false for validation-only runs).
terraform {
  backend "s3" {
    bucket         = "deplyra-tfstate-eu-west-1"
    key            = "aws-production-reference/global/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "deplyra-tfstate-lock"
    encrypt        = true
  }
}
