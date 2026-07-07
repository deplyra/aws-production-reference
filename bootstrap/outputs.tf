output "state_bucket_name" {
  description = "Name of the S3 remote-state bucket (put this in each env backend.tf)."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  description = "ARN of the S3 remote-state bucket."
  value       = aws_s3_bucket.state.arn
}

output "lock_table_name" {
  description = "Name of the DynamoDB state-lock table."
  value       = aws_dynamodb_table.lock.id
}

output "kms_key_arn" {
  description = "ARN of the KMS key encrypting the state bucket."
  value       = aws_kms_key.state.arn
}
