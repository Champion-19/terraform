
# LIST: Allowed EC2 instance types
variable "allowed_instance_types" {
  description = "EC2 instance types allowed by this configuration"
  type        = list(string)

  default = [
    "t3.micro",
    "t3.small",
    "t3.medium"
  ]

  validation {
    condition     = length(var.allowed_instance_types) > 0
    error_message = "At least one allowed EC2 instance type must be specified."
  }
}

# OBJECT inside LIST: Configuration for each EC2 instance
variable "instances" {
  description = "Configuration for the two EC2 instances"

  type = list(object({
    name          = string
    instance_type = string
    storage_size  = number
    monitoring    = bool
  }))

  # Validation 1: Exactly two instances
  validation {
    condition     = length(var.instances) == 2
    error_message = "You must define exactly two EC2 instances."
  }

  # Validation 2: Instance names must be unique
  validation {
    condition = length(distinct([
      for instance in var.instances : instance.name
    ])) == length(var.instances)

    error_message = "Each EC2 instance must have a unique name."
  }

  # Validation 3: Instance type must be from the allowed list
  validation {
    condition = alltrue([
      for instance in var.instances :
      contains(var.allowed_instance_types, instance.instance_type)
    ])

    error_message = "An EC2 instance type is not in the allowed_instance_types list."
  }

  # Validation 4: Storage must be between 8 GB and 50 GB
  validation {
    condition = alltrue([
      for instance in var.instances :
      instance.storage_size >= 8 && instance.storage_size <= 50
    ])

    error_message = "EC2 storage size must be between 8 GB and 50 GB."
  }

  # Validation 5: Names cannot be empty
  validation {
    condition = alltrue([
      for instance in var.instances :
      length(trimspace(instance.name)) > 0
    ])

    error_message = "EC2 instance names cannot be empty."
  }
}

# MAP: Common tags applied to EC2 instances
variable "common_tags" {
  description = "Common tags applied to all EC2 instances"
  type        = map(string)

  default = {
    Environment = "dev"
    Project     = "terraform-day-7"
    ManagedBy   = "Terraform"
    Owner       = "DevOps-Team"
  }
}
