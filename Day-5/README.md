# Day 5 – Terraform AWS Infrastructure with Variables

## Overview

In Day-5, I learned how to use Terraform to provision AWS infrastructure using Infrastructure as Code (IaC).

I created an AWS environment containing a VPC, subnet, Internet Gateway, route table, security group, EC2 instance, and an S3 bucket.

I also learned how to define Terraform input variables and use them to make infrastructure configuration more flexible.

## Learning Objectives

- Understand Terraform and AWS provider configuration.
- Configure Terraform version and provider requirements.
- Understand Terraform remote state using an S3 backend.
- Use Terraform data sources to look up an Amazon Linux AMI.
- Create AWS networking resources.
- Deploy an EC2 instance inside a custom VPC.
- Configure security groups and network access.
- Generate random values using the Random provider.
- Create an S3 bucket with a dynamically generated name.
- Understand Terraform input variables and reference them using `var.`.

## Project Structure

```text
Day-5/
│
├── main.tf
├── variables.tf
├── terraform.tfvars
└── README.md
```

### File Description

| File | Purpose |
|---|---|
| `main.tf` | Contains Terraform configuration, providers, data sources, and AWS resources. |
| `variables.tf` | Defines input variables used by the Terraform configuration. |
| `terraform.tfvars` | Supplies custom values for Terraform variables. |
| `README.md` | Documents the project and learning objectives. |

## AWS Resources Created

| Resource | Terraform Resource Type | Purpose |
|---|---|---|
| VPC | `aws_vpc` | Creates a private virtual network. |
| Subnet | `aws_subnet` | Creates a subnet inside the VPC. |
| Internet Gateway | `aws_internet_gateway` | Connects the VPC to the internet. |
| Route Table | `aws_route_table` | Defines network routing rules. |
| Route | `aws_route` | Routes internet-bound traffic through the Internet Gateway. |
| Route Association | `aws_route_table_association` | Associates the route table with the subnet. |
| Security Group | `aws_security_group` | Controls inbound and outbound traffic. |
| EC2 Instance | `aws_instance` | Launches an Amazon Linux EC2 instance. |
| Random String | `random_string` | Generates a random suffix for the S3 bucket name. |
| S3 Bucket | `aws_s3_bucket` | Creates a test S3 bucket. |

## Terraform Concepts Learned

### 1. Terraform and Provider Configuration

Configured Terraform to use:

- Terraform version `>= 1.11.0`
- AWS provider `~> 6.0`
- Random provider `~> 3.0`
- AWS region `us-east-1`

### 2. Remote Backend

Configured an S3 backend to store Terraform state remotely.

The backend configuration uses:

- S3 bucket for remote state storage.
- State file key: `dev/terraform.tfstate`.
- AWS region: `us-east-1`.
- State locking using `use_lockfile = true`.
- Encryption enabled using `encrypt = true`.

**Important:** The S3 backend bucket must already exist before running `terraform init`. It is separate from the test S3 bucket created by this configuration.

### 3. Data Sources

Used the `aws_ami` data source to look up an Amazon Linux AMI.

Data sources allow Terraform to retrieve information about existing AWS resources instead of creating those resources.

### 4. Input Variables

Created an input variable in `variables.tf`:

```hcl
variable "environment" {
  description = "Environment for the resources (dev, staging, prod)"
  type        = string
  default     = "dev"
}
```

Referenced this variable inside `main.tf` using:

```hcl
Environment = var.environment
```

This makes it possible to change the environment without editing every resource.

### 5. Random Provider

Used the `random_string` resource to generate an eight-character random suffix.

This helps create a unique S3 bucket name.

### 6. Resource Dependencies

Learned how Terraform references resources using their resource names and attributes.

For example:

```hcl
vpc_id = aws_vpc.my_vpc.id
```

This references the ID of the VPC created by Terraform.

Terraform uses these references to determine resource dependencies and creation order.

## Infrastructure Architecture

The infrastructure created in this project follows this basic structure:

```text
                 Internet
                    |
             Internet Gateway
                    |
                Route Table
                    |
              Public Subnet
                    |
               Security Group
                    |
                EC2 Instance
                    |
                  VPC
```

Additional resource:

```text
Random String
      |
      v
S3 Test Bucket
```

## Terraform Commands

Run these commands from the `Day-5` directory.

### 1. Initialize Terraform

```bash
terraform init
```

Downloads the required providers and initializes the S3 backend.

### 2. Format Terraform Files

```bash
terraform fmt
```

Formats Terraform configuration files.

### 3. Validate Configuration

```bash
terraform validate
```

Checks whether the Terraform configuration is valid.

### 4. Preview Infrastructure Changes

```bash
terraform plan
```

Shows the infrastructure changes Terraform intends to make.

### 5. Create AWS Infrastructure

```bash
terraform apply
```

Creates the infrastructure after confirmation.

### 6. Destroy Infrastructure

```bash
terraform destroy
```

Destroys the resources managed by this Terraform configuration.

**Note:** Run `terraform destroy` only when you are ready to remove the infrastructure. Check the plan carefully before confirming.

## Security Considerations

- AWS credentials should not be stored inside Terraform files or committed to GitHub.
- Never commit Terraform state files or files containing secrets.
- The EC2 security group currently allows SSH access from `0.0.0.0/0`. This exposes SSH to the entire internet and should be restricted to your own IP address for real environments.
- The EC2 configuration does not currently specify an SSH key pair. A key pair must be configured before attempting key-based SSH access.
- Keep the S3 remote state bucket private and protect access to it.

## What I Learned

By completing Day-5, I gained practical experience with:

- Writing Terraform configurations for AWS.
- Creating networking infrastructure.
- Deploying an EC2 instance inside a custom VPC.
- Configuring security groups and routing.
- Using input variables to make configurations reusable.
- Using Terraform data sources and providers.
- Managing Terraform state remotely with S3.
- Understanding resource dependencies in Terraform.

## Next Learning Goal

Continue learning Terraform by exploring:

- Local values (`locals`).
- Terraform outputs.
- Separate Terraform configuration files.
- Reusable modules.
- Better resource naming conventions and tagging.

---

**Learning Repository:** Terraform – Day-wise Learning

**Day:** 05

**Focus:** AWS Infrastructure Provisioning, Terraform Variables, Providers, Data Sources, and Remote State.