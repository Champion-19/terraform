variable "region" {
  description = "The AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "The name of the S3 bucket"
  type        = string
  default     = "static-website-bucket-demo19"
}

variable "index_document" {
  description = "The index document for the static website"
  type        = string
  default     = "index.html"
}

variable "error_document" {
  description = "The error document for the static website"
  type        = string
  default     = "error.html"
}

variable "tags" {
  description = "Tags to apply to the S3 bucket"
  type        = map(string)
  default = {
    Name        = "MyBucket"
    Environment = "Dev"
  }
}

variable "enable_static_website" {
  description = "Enable static website hosting for the S3 bucket"
  type        = bool
  default     = true
}

variable "static_website_config" {
  description = "Static website configuration for the S3 bucket"
  type = object({
    index_document = string
    error_document = string
  })
  default = {
    index_document = "index.html"
    error_document = "error.html"
  }
}