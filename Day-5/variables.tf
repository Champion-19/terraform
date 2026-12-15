
# ------------------------------------------
# ENVIRONMENT VARIABLE
# ------------------------------------------

variable "environment" {
  description = "Environment for the resources (dev, staging, prod)"
  type        = string
  default     = "dev"
}
