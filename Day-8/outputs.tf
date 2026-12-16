output "backend_test_bucket_names" {
  description = "List of bucket names created with count and splat expression"
  value       = aws_s3_bucket.backend_test[*].bucket
}

output "uat_bucket_map" {
  description = "Map of UAT bucket key to bucket name using a for expression"
  value = {
    for k, b in aws_s3_bucket.uat :
    k => b.bucket
  }
}

output "uat_bucket_list" {
  description = "List of UAT bucket names using values() and splat"
  value       = values(aws_s3_bucket.uat)[*].bucket
}

output "consumer_bucket_name" {
  description = "Name of the consumer bucket created after UAT buckets"
  value       = aws_s3_bucket.consumer.bucket
}
