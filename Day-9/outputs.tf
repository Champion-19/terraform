output "resolved_ami_id" {
  description = "AMI ID resolved by data.aws_ami.amazon_linux"
  value       = data.aws_ami.amazon_linux.id
}

output "current_region" {
  description = "Active AWS region from data.aws_region.current"
  value       = data.aws_region.current.region
}

output "protected_bucket_name" {
  description = "Bucket configured with prevent_destroy and ignore_changes"
  value       = aws_s3_bucket.protected_bucket.bucket
}

output "app_instance_id" {
  description = "EC2 instance ID configured with replace_triggered_by"
  value       = aws_instance.app_server.id
}

output "regional_validation_bucket" {
  description = "Bucket validated with precondition and postcondition"
  value       = aws_s3_bucket.regional_validation.bucket
}

output "app_bucket_names" {
  description = "Map of app bucket keys to generated bucket names"
  value = {
    for k, b in aws_s3_bucket.app_buckets :
    k => b.bucket
  }
}

output "dynamodb_table_name" {
  description = "DynamoDB table demonstrating combined lifecycle rules"
  value       = aws_dynamodb_table.combined_lifecycle_demo.name
}
