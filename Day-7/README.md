# Day 07: Terraform Type Constraints and Variable Validation

Welcome to Day 07 of the Terraform AWS Course!

This lesson focuses on understanding Terraform **Type Constraints**, **Complex Data Types**, and **Variable Validation**.

The goal is to learn how to define structured inputs, validate configuration values, and build reusable Terraform configurations.

---

## 📚 What You'll Learn

- Understanding Terraform type constraints.
- Basic types: `string`, `number`, and `bool`.
- Collection types: `list`, `set`, and `map`.
- Structural types: `tuple` and `object`.
- Defining complex variable types.
- Using validation blocks to restrict invalid inputs.
- Working with locals and common tags.
- Using variables to configure AWS EC2 instances.
- Applying type constraints to real infrastructure scenarios.

---

## 📁 Project Structure

```text
Day-07/
├── backend.tf          # S3 remote backend configuration
├── versions.tf         # Terraform and provider version requirements
├── provider.tf         # AWS provider configuration
├── variables.tf        # Input variables and type constraints
├── locals.tf           # Local values and common tags
├── main.tf             # AWS resource definitions
├── outputs.tf          # Terraform output values
├── terraform.tfvars    # Variable values
└── README.md           # Project documentation
```

---

## 🎯 Key Concepts

### 1. Basic Type Constraints

Terraform supports three basic types:

| Type | Description | Example |
|---|---|---|
| `string` | Text values | `"dev"` |
| `number` | Numeric values | `10`, `3.5` |
| `bool` | Boolean values | `true`, `false` |

Example:

```hcl
variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "instance_count" {
  description = "Number of EC2 instances"
  type        = number
  default     = 2
}

variable "enable_monitoring" {
  description = "Enable EC2 monitoring"
  type        = bool
  default     = false
}
```

### 2. Collection Type Constraints

Collection types allow Terraform to manage multiple values.

#### List

A list stores multiple values of the same type in a specific order.

```hcl
variable "allowed_instance_types" {
  type = list(string)

  default = [
    "t3.micro",
    "t3.small",
    "t3.medium"
  ]
}
```

Access an element using its index:

```hcl
var.allowed_instance_types[0]
```

#### Set

A set stores unique values without guaranteeing their order.

```hcl
variable "availability_zones" {
  type = set(string)

  default = [
    "us-east-1a",
    "us-east-1b",
    "us-east-1c"
  ]
}
```

Important: Sets do not preserve a guaranteed order. Avoid relying on positional indexing after converting a set into a list.

#### Map

A map stores key-value pairs.

```hcl
variable "instance_tags" {
  type = map(string)

  default = {
    Environment = "dev"
    Project     = "terraform-course"
    Owner       = "devops-team"
  }
}
```

Access a value:

```hcl
var.instance_tags["Environment"]
```

### 3. Structural Type Constraints

Structural types allow Terraform to define more complex data structures.

#### Tuple

A tuple can contain values of different types in a fixed order.

```hcl
variable "network_config" {
  type = tuple([string, string, number])

  default = [
    "10.0.0.0/16",
    "10.0.1.0/24",
    80
  ]
}
```

Access elements:

```hcl
var.network_config[0]
var.network_config[1]
var.network_config[2]
```

#### Object

An object defines named attributes, each with a specified type.

```hcl
variable "server_config" {
  type = object({
    name         = string
    instance_type = string
    monitoring   = bool
    storage_gb   = number
    backup_enabled = bool
  })

  default = {
    name           = "web-server"
    instance_type  = "t3.micro"
    monitoring     = true
    storage_gb     = 20
    backup_enabled = false
  }
}
```

Access object attributes:

```hcl
var.server_config.name
var.server_config.instance_type
var.server_config.storage_gb
```

---

## 4. Variable Validation

Validation blocks allow us to define rules that input values must satisfy.

Example:

```hcl
variable "instance_type" {
  description = "Allowed EC2 instance type"
  type        = string
  default     = "t3.micro"

  validation {
    condition = contains(
      ["t3.micro", "t3.small", "t3.medium"],
      var.instance_type
    )

    error_message = "Choose a supported instance type."
  }
}
```

If an invalid value is supplied, Terraform displays the validation error instead of proceeding with an invalid configuration.

### Common Validation Use Cases

- Restricting allowed EC2 instance types.
- Checking minimum and maximum storage sizes.
- Validating environment names.
- Checking CIDR block formats.
- Ensuring required tags are present.
- Preventing invalid configuration values.

---

## 5. Locals and Common Tags

Locals allow us to define reusable expressions and values.

Example:

```hcl
locals {
  common_tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Project     = "Terraform-Course"
  }
}
```

Locals can then be reused in resources:

```hcl
tags = local.common_tags
```

This reduces repeated code and helps maintain consistent resource tags.

---

## 6. Practical AWS Implementation

This lesson applies type constraints and validation to AWS EC2 configuration.

The configuration demonstrates:

- EC2 instance configuration using variables.
- Instance type selection.
- Configurable instance count.
- Storage size configuration.
- Detailed monitoring.
- Public IP configuration.
- Security group ingress and egress rules.
- Availability zone configuration.
- Common resource tags.
- Object-based server configuration.
- List and map variables.

The intention is to make the infrastructure configurable through input variables rather than hardcoding every value inside resource blocks.

---

## 🚀 Quick Start

### Prerequisites

- Terraform >= 1.11.0
- AWS CLI installed and configured.
- AWS credentials with the necessary permissions.
- Basic understanding of Terraform resources and variables.

### Step 1: Navigate to the project directory

```bash
cd Day-07
```

### Step 2: Initialize Terraform

```bash
terraform init
```

### Step 3: Format Terraform files

```bash
terraform fmt -recursive
```

### Step 4: Validate the configuration

```bash
terraform validate
```

### Step 5: Review the execution plan

```bash
terraform plan
```

### Step 6: Apply the configuration

```bash
terraform apply
```

Review the plan and confirm before creating AWS resources.

### Step 7: View outputs

```bash
terraform output
```

### Step 8: Destroy resources after practice

```bash
terraform destroy
```

---

## 🔍 Important Best Practices

1. Always specify variable types explicitly.
2. Use meaningful variable names and descriptions.
3. Use validation blocks to prevent invalid inputs.
4. Use `object` for structured configurations.
5. Use `map` for key-value configuration data.
6. Use `list` when element ordering matters.
7. Use `set` when uniqueness matters and ordering does not.
8. Keep reusable values in locals.
9. Use common tags to organize AWS resources.
10. Avoid unnecessary hardcoding.
11. Review Terraform plans before applying changes.
12. Keep AWS credentials and sensitive information outside Git.

---

## ⚠️ Important Notes

- Availability zones and AMI IDs must be valid in the configured AWS region.
- EC2 instance availability and pricing depend on the AWS account and region.
- Free Tier eligibility is not guaranteed.
- Avoid exposing SSH access to `0.0.0.0/0` in real infrastructure.
- Use separate Terraform state keys for different day-wise projects.
- Never commit Terraform state files or AWS credentials to GitHub.
- A variable declaration alone does not create infrastructure. Its values must be referenced by resources or other expressions.

---

## 🧪 Hands-on Practice

To strengthen your understanding, practise these exercises:

1. Change the EC2 instance type using a variable.
2. Add another allowed instance type.
3. Change the storage size and observe the plan.
4. Add a new tag to the common tags map.
5. Add another availability zone.
6. Modify the object configuration to include another attribute.
7. Enter an invalid instance type and observe the validation error.
8. Enter an invalid storage size and test your validation rules.
9. Experiment with lists, maps, sets, tuples, and objects independently.
10. Explain how Terraform handles each type constraint.

---

## 🎓 Learning Outcomes

After completing Day-07, you should be able to:

- Understand Terraform's basic and complex data types.
- Define variables using appropriate type constraints.
- Work with lists, sets, maps, tuples, and objects.
- Create structured infrastructure configurations.
- Apply validation rules to input variables.
- Use locals to reduce code duplication.
- Build more reusable and maintainable Terraform configurations.
- Troubleshoot invalid variable values.

---

## 🔗 Additional Resources

- [Terraform Type Constraints](https://developer.hashicorp.com/terraform/language/expressions/type-constraints)
- [Terraform Input Variables](https://developer.hashicorp.com/terraform/language/values/variables)
- [Terraform Variable Validation](https://developer.hashicorp.com/terraform/language/block/variable#custom-validation-rules)
- [Terraform Local Values](https://developer.hashicorp.com/terraform/language/values/locals)

---

## 🎯 Next Steps

**Day-08: Terraform Meta-Arguments**

Upcoming topics:

- `count`
- `for_each`
- `depends_on`
- `lifecycle`
- `provider`
- `for` expressions
- Splat expressions
- Output transformations

The next lesson will focus on creating and managing multiple infrastructure resources efficiently using Terraform meta-arguments.

---

**Happy Learning! 🚀**