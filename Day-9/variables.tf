variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "ERROR: environment must be one of 'dev', 'test', or 'prod'."
  }
}

variable "ec2_instance_type" {
  description = "EC2 instance type for Day-09 exercises"
  type        = string
  default     = "t3.micro"
}

variable "allowed_regions" {
  description = "List of AWS regions allowed by lifecycle preconditions"
  type        = list(string)
  default = [
    "us-east-1",
    "us-west-2"
  ]
}

variable "bucket_names" {
  description = "Set of S3 bucket prefixes created with for_each and create_before_destroy"
  type        = set(string)
  default = [
    "day09-app-logs",
    "day09-app-assets"
  ]
}

variable "resource_tags" {
  description = "Common tags applied across Day-09 resources"
  type        = map(string)
  default = {
    Project = "TerraformDay09"
    Managed = "Terraform"
  }
}
