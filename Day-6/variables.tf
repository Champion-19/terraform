# ------------------------------------------
# ENVIRONMENT VARIABLE
# ------------------------------------------

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "staging"
}

# ------------------------------------------
# S3 BUCKET NAME VARIABLE
# ------------------------------------------

variable "bucket_name" {
  description = "Base name for the S3 bucket"
  type        = string
  default     = "my-terraform-bucket"
}
