# Remote state for the dev environment. The bucket + lock table are created once
# by ../../bootstrap. Initialise with:  terraform init  (CI uses -backend=false).
terraform {
  backend "s3" {
    bucket         = "deplyra-tfstate-eu-west-1"
    key            = "aws-production-reference/dev/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "deplyra-tfstate-lock"
    encrypt        = true
  }
}
