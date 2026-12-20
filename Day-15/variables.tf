variable "primary_region" {
  description = "Primary AWS region for the requester VPC"
  type        = string
  default     = "us-east-1"
}

variable "secondary_region" {
  description = "Secondary AWS region for the accepter VPC"
  type        = string
  default     = "us-west-1"
}

variable "instance_type" {
  description = "EC2 instance type for both regions"
  type        = string
  default     = "t3.micro"
}


variable "ssh_allowed_cidrs" {
  description = "CIDR blocks permitted for SSH access (restrict to your IP in real setups)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "tags" {
  description = "Base tags applied across Day 15 resources"
  type        = map(string)
  default = {
    Environment = "lab"
  }
}
