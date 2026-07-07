# bootstrap

Creates the **remote-state backend** that every other root in this repo relies on:

- an encrypted, versioned S3 bucket (`deplyra-tfstate-eu-west-1` by default) with
  a dedicated rotating KMS key, public access fully blocked, a TLS-only bucket
  policy, and a lifecycle rule that bounds old state versions;
- a DynamoDB lock table (`deplyra-tfstate-lock`) with encryption + point-in-time
  recovery for state locking.

This root uses **local state** on purpose — it is the one thing that cannot store
its state in the backend it is creating.

## Usage (run once per account)

```bash
cd bootstrap
terraform init          # local backend
terraform apply         # creates the bucket + lock table
```

After this succeeds, the `bucket` / `dynamodb_table` names here match the
`backend "s3"` blocks in `envs/*/backend.tf` and `global/backend.tf`, so those
roots can `terraform init` against real remote state.

Keep the generated `bootstrap/terraform.tfstate` safe (it is git-ignored). If you
prefer, migrate it into the bucket afterwards with a `backend "s3"` block keyed at
`aws-production-reference/bootstrap/terraform.tfstate`.
