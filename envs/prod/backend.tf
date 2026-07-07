# Remote state for the prod environment.
terraform {
  backend "s3" {
    bucket         = "deplyra-tfstate-eu-west-1"
    key            = "aws-production-reference/prod/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "deplyra-tfstate-lock"
    encrypt        = true
  }
}
