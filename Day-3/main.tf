terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  # Configuration options
  region = "us-east-1"
}

# Create a S3 bucket
resource "aws_s3_bucket" "tf_test_baiva_demo1" {
  bucket = "my-tf-test-baiv-demo1"

  tags = {
    Name        = "My bucket"
    Environment = "Dev"
  }
  # Enable S3 bucket versioning

}


# Enable S3 bucket versioning
resource "aws_s3_bucket_versioning" "tf_test_baiva_demo1" {
  bucket = aws_s3_bucket.tf_test_baiva_demo1.id

  versioning_configuration {
    status = "Enabled"
  }
}