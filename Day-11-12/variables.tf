variable "environment" {
  description = "The environment for the instance"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "The AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "ingress_rules" {
  description = "List of ingress rules for the security group"
  type = list(object({
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

}

variable "instance_count" {
  description = "Number of instances to create"
  type        = number
  default     = 1
}

variable "instance_type" {
  description = "The type of instance to create"
  type        = string
  default     = "t3.micro"
}
variable "instance_public_ip" {
  description = "Whether to assign a public IP to the instance"
  type        = bool
  default     = true
}

variable "instance_sizes" {
  description = "Mapping of environment to instance sizes"
  type        = map(string)
  default = {
    dev  = "t3.micro"
    prod = "t3.small"
  }
}

variable "allowed_ports" {
  description = "Comma-separated list of allowed ports"
  type        = string
  default     = "22,80"
}
variable "project_name" {
  description = "The name of the project"
  type        = string
  default     = "Terraform Demo"
}

variable "default_tags" {
  description = "Default tags to apply to resources"
  type        = map(string)
  default = {
    Owner       = "DevOps Team"
    Environment = "Development"
  }
}

variable "environment_tags" {
  description = "Environment-specific tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "Development"
  }
}