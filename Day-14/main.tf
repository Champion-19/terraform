# Static website hosting via private S3 bucket + CloudFront OAC (default *.cloudfront.net domain)

resource "aws_s3_bucket" "static_website_bucket" {
  bucket = local.final_bucket_name

  tags = {
    Name        = "MyBucket"
    Environment = "Dev"
  }
}
resource "random_id" "bucket_id" {
  byte_length = 4
}

locals {
  final_bucket_name = "${var.bucket_name}-${random_id.bucket_id.hex}"
}


resource "aws_s3_bucket_website_configuration" "static_website_config" {
  bucket = aws_s3_bucket.static_website_bucket.id

  index_document {
    suffix = var.static_website_config.index_document
  }

  error_document {
    key = var.static_website_config.error_document
  }
}

resource "aws_s3_bucket_public_access_block" "static_website_public_access" {
  bucket = aws_s3_bucket.static_website_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "static_website_bucket_policy" {
  bucket = aws_s3_bucket.static_website_bucket.id

  depends_on = [aws_s3_bucket_public_access_block.static_website_public_access]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontReadObjects"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.static_website_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.static_website_distribution.arn
          }
        }
      },
      {
        Sid       = "AllowCloudFrontListBucket"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:ListBucket"
        Resource  = aws_s3_bucket.static_website_bucket.arn
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.static_website_distribution.arn
          }
        }
      }
    ]
  })
}

resource "aws_s3_object" "objects" {
  for_each = fileset("${path.module}/www", "**")

  key    = each.value
  bucket = aws_s3_bucket.static_website_bucket.id
  source = "${path.module}/www/${each.value}"
  etag   = filemd5("${path.module}/www/${each.value}")

  content_type = lookup({
    "html" = "text/html"
    "css"  = "text/css"
    "js"   = "application/javascript"
    "png"  = "image/png"
    "jpg"  = "image/jpeg"
    "jpeg" = "image/jpeg"
    "gif"  = "image/gif"
    "svg"  = "image/svg+xml"
    "ico"  = "image/x-icon"
  }, element(split(".", each.value), length(split(".", each.value)) - 1), "application/octet-stream")
}

resource "aws_cloudfront_origin_access_control" "static_website_oac" {
  name                              = "static-website-oac"
  description                       = "Origin Access Control for static website S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "static_website_distribution" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "Static website distribution"
  default_root_object = var.static_website_config.index_document
  price_class         = "PriceClass_100"


  
  origin {
    domain_name              = aws_s3_bucket.static_website_bucket.bucket_regional_domain_name
    origin_id                = "S3-${aws_s3_bucket.static_website_bucket.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.static_website_oac.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.static_website_bucket.id}"
    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }
    
  }

  custom_error_response {
    error_code         = 403
    response_code      = 404
    response_page_path = "/${var.static_website_config.error_document}"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 404
    response_page_path = "/${var.static_website_config.error_document}"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
    tags = merge(var.tags, {
    Name = "day14-static-website-demo19"
  })

}
