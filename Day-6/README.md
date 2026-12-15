# Day 6 – Terraform Project Structure, Locals, Outputs & Remote Backend

## 1. Overview

In Day-6, I learned how to organize Terraform configurations into multiple files instead of keeping everything inside a single `main.tf`.

I worked with Terraform input variables, local values, output variables, provider configuration, and remote backend configuration.

I also improved my AWS infrastructure configuration by using reusable local values for common resource tags and dynamically generating an S3 bucket name.

The main objective was to understand how Terraform files work together to create a clean, reusable, and maintainable Infrastructure as Code (IaC) project.

## 2. Learning Objectives

- Understand how to organize Terraform code into multiple `.tf` files.
- Learn the difference between input variables and local values.
- Use `locals` to define reusable values.
- Apply common tags across AWS resources.
- Generate dynamic resource names using Terraform expressions.
- Understand Terraform output variables.
- Export AWS resource IDs, ARNs, and public IP addresses.
- Configure an S3 remote backend.
- Understand how Terraform automatically loads multiple configuration files.
- Improve Terraform code readability and maintainability.

## 3. Project Structure

```text
Day-6/
│
├── .terraform/
├── backend.tf
├── main.tf
├── variables.tf
├── locals.tf
├── provider.tf
├── output.tf
├── terraform.tfvars
└── README.md
```

### File Description

| File | Purpose |
|---|---|
| `main.tf` | Defines AWS infrastructure resources and data sources. |
| `variables.tf` | Defines input variables such as environment and bucket name. |
| `locals.tf` | Defines reusable local values, common tags, and dynamic bucket naming. |
| `provider.tf` | Configures AWS and Random providers. |
| `backend.tf` | Configures the S3 remote backend for Terraform state storage. |
| `output.tf` | Displays useful information after Terraform operations. |
| `terraform.tfvars` | Provides custom values for input variables. |
| `README.md` | Documents the project and learning concepts. |

## 4. AWS Resources Created

The Day-6 configuration builds on the AWS infrastructure created in Day-5.

| Resource | Terraform Resource | Purpose |
|---|---|---|
| VPC | `aws_vpc` | Creates a virtual private network. |
| Subnet | `aws_subnet` | Creates a subnet inside the VPC. |
| Internet Gateway | `aws_internet_gateway` | Provides internet connectivity to the VPC. |
| Route Table | `aws_route_table` | Defines network routing rules. |
| Route | `aws_route` | Routes internet traffic through the Internet Gateway. |
| Route Association | `aws_route_table_association` | Associates the route table with the subnet. |
| Security Group | `aws_security_group` | Controls inbound and outbound traffic. |
| EC2 Instance | `aws_instance` | Launches an Amazon Linux EC2 instance. |
| Random String | `random_string` | Generates a random suffix for the bucket name. |
| S3 Bucket | `aws_s3_bucket` | Creates a test S3 bucket. |

## 5. Terraform Concepts Learned

### 5.1 Multiple Terraform Files

Previously, most of the Terraform configuration was maintained in `main.tf`.

In Day-6, I separated the configuration into multiple files based on their responsibilities.

Terraform automatically loads all `.tf` files in the same working directory.

There is no need to import one Terraform file into another.

### 5.2 Input Variables – variables.tf

Input variables allow users to provide values to Terraform configurations.

Example:

```hcl
variable "environment" {
  description = "Environment name"
  type        = string
  default     = "staging"
}

variable "bucket_name" {
  description = "S3 bucket name"
  type        = string
  default     = "my-terraform-bucket"
}
```

Variables can be referenced using:

```hcl
var.environment
var.bucket_name
```

**Benefits:**
- Avoid hardcoding configurable values.
- Reuse the same configuration across environments.
- Override default values without modifying resource definitions.

### 5.3 Local Values – locals.tf

Local values are used to define reusable values inside Terraform.

Example:

```hcl
locals {
  common_tags = {
    Environment = var.environment
    Project     = "Terraform-Demo"
    Owner       = "DevOps-Team"
  }

  full_bucket_name = "${var.environment}-${var.bucket_name}-${random_string.suffix.result}"
}
```

**Benefits of locals:**
- Avoid repeating the same values.
- Maintain consistent resource tags.
- Create reusable resource naming conventions.
- Calculate values using input variables and resource attributes.

### 5.4 Random String Resource

Used the Random provider to generate a unique suffix.

Example:

```hcl
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}
```

The generated value is referenced using:

```hcl
random_string.suffix.result
```

This helps generate a unique S3 bucket name.

Example:

```text
staging-my-terraform-bucket-a1b2c3
```

The actual generated suffix will vary.

### 5.5 Output Variables – output.tf

Output variables display useful information after Terraform operations.

In Day-6, I configured outputs to retrieve important AWS resource information and local values.

| Output Name | Information Returned |
|---|---|
| `bucket_name` | Full bucket name generated using local values. |
| `bucket_arn` | ARN of the S3 bucket. |
| `environment` | Environment from the input variable. |
| `tags` | Common tags defined in local values. |
| `vpc_id` | ID of the VPC. |
| `subnet_id` | ID of the subnet. |
| `internet_gateway_id` | ID of the Internet Gateway. |
| `route_table_id` | ID of the route table. |
| `security_group_id` | ID of the security group. |
| `instance_id` | ID of the EC2 instance. |
| `instance_public_ip` | Public IP address of the EC2 instance. |

Example:

```hcl
output "bucket_name" {
  description = "Full bucket name with environment prefix"
  value       = local.full_bucket_name
}
```

Another example:

```hcl
output "instance_public_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.demo_instance.public_ip
}
```

**Commands to view outputs:**

View all outputs:

```bash
terraform output
```

View a specific output:

```bash
terraform output instance_public_ip
```

Outputs make it easier to retrieve important information without manually searching through the AWS console.

### 5.6 Remote Backend – backend.tf

Configured an S3 backend to store Terraform state remotely.

Backend configuration:

- S3 bucket: `terraform-state-bucket-demo19-469117052106-us-east-1-an`
- State file key: `dev/terraform.tfstate`
- AWS region: `us-east-1`
- State locking: Enabled using `use_lockfile = true`
- Encryption: Enabled using `encrypt = true`

**Why use a remote backend?**

- Stores Terraform state remotely in S3.
- Allows teams to work with shared state.
- Supports state locking to prevent concurrent state modifications.
- Keeps Terraform state outside the local project directory.

Important: The S3 backend bucket must already exist before running `terraform init`. It is different from the test S3 bucket created inside `main.tf`.

### 5.7 Provider Configuration – provider.tf

Provider configuration defines which cloud providers Terraform uses.

This project uses:

- AWS provider.
- Random provider.
- AWS region: `us-east-1`.

The provider requirements and version constraints are configured in the Terraform configuration.

## 6. Terraform Architecture

```text
                Terraform Configuration
                          |
       -----------------------------------------
       |          |          |                 |
    main.tf   variables.tf locals.tf       provider.tf
       |          |          |                 |
       -----------------------------------------
                          |
                     AWS Provider
                          |
                 AWS Infrastructure
                          |
       -----------------------------------------
       |          |          |                 |
      VPC       Subnet       EC2            S3 Bucket
       |          |          |                 |
       -----------------------------------------
                          |
                       output.tf
                          |
                Terraform Outputs
```

Remote state is configured separately through `backend.tf`.

## 7. Terraform Commands

Run these commands from the `Day-6` directory.

### Step 1: Initialize Terraform

```bash
terraform init
```

Initializes the working directory, downloads providers, and configures the remote backend.

### Step 2: Format Configuration

```bash
terraform fmt
```

Formats Terraform configuration files.

### Step 3: Validate Configuration

```bash
terraform validate
```

Checks the configuration for syntax and structural errors.

### Step 4: Preview Infrastructure Changes

```bash
terraform plan
```

Shows the infrastructure changes Terraform intends to make.

### Step 5: Apply Infrastructure

```bash
terraform apply
```

Creates or updates infrastructure after confirmation.

### Step 6: View Outputs

```bash
terraform output
```

Displays all configured Terraform outputs.

### Step 7: View Specific Output

```bash
terraform output instance_public_ip
```

Displays the public IP address of the EC2 instance.

### Step 8: Destroy Infrastructure

```bash
terraform destroy
```

Destroys the resources managed by this Terraform configuration.

Always review the destruction plan before confirming.

## 8. Security Considerations

- Never commit AWS credentials to GitHub.
- Never commit Terraform state files or sensitive variable files.
- Keep the remote S3 backend bucket private.
- Restrict SSH access instead of allowing `0.0.0.0/0`.
- Configure an EC2 key pair before attempting key-based SSH access.
- Review Terraform plans before applying or destroying infrastructure.

## 9. What I Learned

By completing Day-6, I gained practical experience with:

- Organizing Terraform projects using multiple files.
- Understanding input variables and local values.
- Creating reusable common tags.
- Generating dynamic resource names.
- Using Terraform output variables.
- Accessing AWS resource attributes through outputs.
- Configuring an S3 remote backend.
- Separating provider and backend configurations.
- Making Terraform projects cleaner and easier to maintain.

## 10. Next Learning Goal

Continue learning Terraform by exploring:

- Terraform modules.
- Resource lifecycle meta-arguments.
- `count` and `for_each`.
- Conditional expressions.
- Data sources in more detail.
- Terraform workspaces.

---

**Learning Repository:** Terraform – Day-wise Learning

**Day:** 06

**Focus:** Terraform File Structure, Input Variables, Local Values, Outputs, Providers, and S3 Remote Backend.