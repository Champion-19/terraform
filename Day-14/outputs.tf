output "bucket_name" {
  description = "The name of the S3 bucket"
  value       = aws_s3_bucket.static_website_bucket.bucket
}

output "cloudfront_distribution_domain_name" {
  description = "The domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_website_distribution.domain_name
}

output "cloudfront_distribution_id" {
  description = "The ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_website_distribution.id
}

output "cloudfront_distribution_status" {
  description = "The status of the CloudFront distribution"
  value       = aws_cloudfront_distribution.static_website_distribution.status
}
