```markdown
# Day 9 – Terraform Lifecycle Meta-Arguments (AWS)

## 1. Overview

In Day-09, I practiced Terraform `lifecycle` meta-arguments alongside AWS data sources (`aws_ami`, `aws_region`, `aws_availability_zones`) and `random_id` in `us-east-1` using S3 remote state with state locking.

I worked with `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `precondition`, `postcondition`, `create_before_destroy`, and combining lifecycle rules on resources such as S3 buckets, security groups, EC2 instances, and DynamoDB tables.

The main objective was to understand how Terraform controls resource replacement and destruction order, handles external drift or tag changes, and enforces pre-creation and post-creation validation rules.

## 2. Learning Objectives

- Use `data` sources (`aws_ami`, `aws_region`, `aws_availability_zones`) with proper `AND` filter matching and `data.aws_region.current.region`.
- Understand how `prevent_destroy` blocks Terraform destruction and when to toggle it for safe testing and cleanup.
- Use `ignore_changes` (including map keys like `tags["owner"]` or `tags["Demo"]`) to handle external/console edits while watching out for case sensitivity and hidden drift.
- Trigger replacement of a dependent resource using `replace_triggered_by` when a referenced resource or attribute changes.
- Enforce pre-deployment checks with `precondition` and post-creation checks with `postcondition` (using `self` attributes).
- Apply `create_before_destroy` and combine lifecycle rules thoughtfully while avoiding bucket name collisions and leftover billable resources.

## 3. Project Structure

```text
day-9/
│
├── .terraform/
├── backend.tf
├── versions.tf
├── provider.tf
├── variables.tf
├── main.tf
├── outputs.tf
└── README.md
```

### File Description

| File | Purpose |
|---|---|
| `backend.tf` | Configures the S3 remote backend with state locking and encryption in `us-east-1`. |
| `versions.tf` | Sets Terraform (`>= 1.11.0`) and provider version constraints (`hashicorp/aws` `~> 6.0`, `hashicorp/random` `~> 3.0`). |
| `provider.tf` | Configures the AWS provider for `us-east-1`. |
| `variables.tf` | Defines input variables (`environment`, `ec2_instance_type`, `allowed_regions`, `bucket_names`, `resource_tags`) and validation rules. |
| `main.tf` | Declares data sources, `random_id`, S3 buckets, security group, EC2 instance, and DynamoDB table with lifecycle rules. |
| `outputs.tf` | Exports resolved AMI ID, region, bucket names, EC2 instance ID, and DynamoDB table name. |
| `README.md` | Documents the Day-09 project, lifecycle rules, commands, and cleanup habits. |

## 4. Resources & Data Sources in Exercises

| Type | Terraform Identifier | Purpose |
|---|---|---|
| AMI Data Source | `data.aws_ami.amazon_linux` | Looks up a matching Amazon Linux AMI in `us-east-1`. |
| Region Data Source | `data.aws_region.current` | Reads active AWS region metadata (`.region`). |
| AZ Data Source | `data.aws_availability_zones.available` | Reads available AZs in the region. |
| Random Suffix | `random_id.day09_suffix` | Generates unique hex suffixes to avoid S3/SG/table name collisions. |
| Protected Bucket | `aws_s3_bucket.protected_bucket` | Demonstrates `prevent_destroy` and `ignore_changes` on tags. |
| Security Group & EC2 | `aws_security_group.app_sg`, `aws_instance.app_server` | Demonstrates `replace_triggered_by` when a trigger attribute changes. |
| Validated Bucket | `aws_s3_bucket.regional_validation` | Demonstrates `precondition` (allowed regions) and `postcondition` (`self.tags`). |
| App Buckets | `aws_s3_bucket.app_buckets` | Demonstrates `for_each` with `create_before_destroy`. |
| Combined Lifecycle Table | `aws_dynamodb_table.combined_lifecycle_demo` | Demonstrates combining `create_before_destroy`, `ignore_changes`, `precondition`, and `postcondition`. |

## 5. Terraform Concepts Learned

### 5.1 `prevent_destroy` & `create_before_destroy`

`prevent_destroy = true` stops Terraform from destroying a resource, while `create_before_destroy = true` creates a replacement before destroying the existing one when replacement occurs.

Example:

```hcl
lifecycle {
  create_before_destroy = true
  prevent_destroy       = false
}
```

### 5.2 `ignore_changes`

`ignore_changes` tells Terraform to ignore changes to specified attributes or map keys (matching exact case, such as `tags["owner"]` or `tags["Demo"]`).

Example:

```hcl
lifecycle {
  ignore_changes = [
    tags["owner"]
  ]
}
```

### 5.3 `replace_triggered_by`

`replace_triggered_by` forces a resource to be replaced (`-/+`) when a referenced resource or attribute changes, even if the resource's own arguments did not change.

Example:

```hcl
lifecycle {
  replace_triggered_by = [
    aws_security_group.app_sg.tags["Version"]
  ]
}
```

### 5.4 `precondition` & `postcondition`

- `precondition` runs **before** creating or updating the resource and fails fast if `condition` is false.
- `postcondition` runs **after** creating or updating the resource and validates resulting state (such as `self.tags` or `self.billing_mode`).

Example:

```hcl
lifecycle {
  precondition {
    condition     = contains(var.allowed_regions, data.aws_region.current.region)
    error_message = "ERROR: Resource creation not allowed in ${data.aws_region.current.region}."
  }

  postcondition {
    condition     = contains(keys(self.tags), "Demo")
    error_message = "ERROR: Missing required 'Demo' tag after resource creation."
  }
}
```

### 5.5 Data Sources & Remote Backend

- Data sources read existing AWS information during planning/refresh without creating managed infrastructure.
- Use `data.aws_region.current.region` in AWS Provider `~> 6.0` rather than the deprecated `.name` attribute.
- State is stored remotely in S3 (`us-east-1`) with state locking enabled.

## 6. Terraform Workflow Flow

```text
                Terraform Configuration
                          |
       -----------------------------------------
       |          |          |                 |
    main.tf   variables.tf versions.tf      provider.tf
       |          |          |                 |
       -----------------------------------------
                          |
           Data Sources & AWS/Random Providers
                          |
         S3, EC2, Security Group & DynamoDB
                          |
                       outputs.tf
                          |
                  Terraform Outputs
```

Remote state and locking are managed through `backend.tf` in `us-east-1`.

## 7. Terraform Commands

Run these commands from the `day-9` directory.

### Step 1: Initialize Terraform

```bash
terraform init
```

### Step 2: Format Configuration

```bash
terraform fmt
```

### Step 3: Validate Configuration

```bash
terraform validate
```

### Step 4: Preview Infrastructure Changes

```bash
terraform plan
```

### Step 5: Apply Infrastructure (When Testing)

```bash
terraform apply
```

### Step 6: View Outputs

```bash
terraform output
```

### Step 7: Destroy Test Infrastructure

```bash
terraform destroy
```

Ensure `prevent_destroy` is `false` (or commented out) before destroying protected test resources, and run `terraform destroy` after testing so EC2 instances, DynamoDB tables, and test buckets are cleaned up.

## 8. Security & Cost Safety Considerations

- Never commit AWS credentials, `.terraform/`, `.tfstate`, `.tfstate.backup`, plan files, or secret `.tfvars` files to GitHub.
- Destroy EC2 instances, Auto Scaling Groups, DynamoDB tables, and temporary buckets when done practicing in `us-east-1` to avoid ongoing charges.
- Be cautious with broad `ignore_changes` rules so real drift or unintended updates are not masked.

## 9. What I Learned

- How `data` source filters combine with `AND` logic and how to use `data.aws_region.current.region` cleanly.
- How `ignore_changes` interacts with case-sensitive map keys, console edits, and state/outputs.
- How `replace_triggered_by` forces replacement based on an external trigger attribute.
- How `precondition` and `postcondition` validate before and after resource changes.

## 10. Next Learning Goal

Continue to **Day 10** to explore:
- Dynamic blocks (`dynamic`) for generating nested configuration blocks cleanly.
- Advanced Terraform expressions, functions, and conditionals.
- Reusable module patterns and production best practices.

---

**Learning Repository:** Terraform – Day-wise Learning

**Day:** 09

**Focus:** Lifecycle Meta-Arguments (`create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `precondition`, `postcondition`) and Data Sources.
```