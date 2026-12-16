variable "uat_buckets" {
  description = "Map of UAT bucket keys to bucket naming and purpose metadata"
  type = map(object({
    name_part = string
    purpose   = string
  }))
  default = {
    logs = {
      name_part = "uat-app-logs"
      purpose   = "audit-logging"
    }
    artifacts = {
      name_part = "uat-build-artifacts"
      purpose   = "ci-cd"
    }
    backups = {
      name_part = "uat-db-backups"
      purpose   = "disaster-recovery"
    }
    reports = {
      name_part = "uat-analytics-reports"
      purpose   = "reporting"
    }
  }
}

variable "backend_bucket_count" {
  description = "Number of test backend buckets and random suffixes to create"
  type        = number
  default     = 2
}
