```markdown
# Day 8 – Terraform Meta-Arguments, `for` Expressions & Splat Expressions

## 1. Overview

In Day-08, I practiced Terraform meta-arguments and collection expressions to create multiple AWS S3 bucket resources and random suffixes dynamically instead of repeating static resource blocks.

I worked with `count`, `for_each` (using a map of objects), `depends_on`, `lifecycle` (`prevent_destroy`), input variables (`var.uat_buckets`), `for` expressions, `values()`, and splat expressions (`[*]`).

The main objective was to understand how Terraform tracks indexed vs. keyed instances in state, controls creation/destroy order, protects resources from accidental Terraform destruction, and formats outputs cleanly.

## 2. Learning Objectives

- Understand how `count` and `count.index` create numerically indexed resource instances.
- Learn why `for_each` with `each.key` and `each.value` is preferred over `count` for named/keyed resources.
- Pass a `map(object)` into `for_each` to configure multiple buckets with distinct prefixes and tags from a single resource block.
- Use `depends_on` when explicit creation or destroy ordering is needed without a direct attribute reference.
- Understand how `lifecycle` (`prevent_destroy`) blocks Terraform destruction and how external/console deletions behave during `terraform plan`.
- Transform and extract attributes using `for` expressions, `values()`, and splat expressions (`[*]`).
- Move configurable bucket definitions into `variables.tf`.

## 3. Project Structure

```text
day-8/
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
| `backend.tf` | Configures the S3 remote backend with `use_lockfile = true` and encryption in `us-east-1`. |
| `versions.tf` | Sets Terraform (`>= 1.11.0`) and provider version constraints (`hashicorp/aws` `~> 6.0`, `hashicorp/random` `~> 3.6`). |
| `provider.tf` | Configures the AWS provider for `us-east-1`. |
| `variables.tf` | Defines `var.uat_buckets` (`map(object)`) for UAT bucket naming and purpose tags. |
| `main.tf` | Declares `random_string` and `aws_s3_bucket` resources using `count`, `for_each`, `depends_on`, and `lifecycle`. |
| `outputs.tf` | Exports bucket names using splat expressions, `for` expressions, `values()`, and direct attributes. |
| `README.md` | Documents the Day-08 project, concepts, commands, and safety habits. |

## 4. Resources Created in Exercises

| Resource | Terraform Resource | Purpose |
|---|---|---|
| Backend Suffixes | `random_string.backend_suffix` | Generates random lowercase suffixes using `count`. |
| Backend Test Buckets | `aws_s3_bucket.backend_test` | Creates test S3 buckets using `count` and `count.index`. |
| UAT Suffixes | `random_string.uat_suffix` | Generates per-key random suffixes using `for_each = var.uat_buckets`. |
| UAT Buckets | `aws_s3_bucket.uat` | Creates UAT S3 buckets (`logs`, `artifacts`, `backups`, `reports`) with `Environment` and `Purpose` tags. |
| Consumer Bucket | `aws_s3_bucket.consumer` | Demonstrates `depends_on = [aws_s3_bucket.uat]` ordering. |
| Protected Bucket | `aws_s3_bucket.protected` | Demonstrates `lifecycle` (`prevent_destroy`) behavior. |

## 5. Terraform Concepts Learned

### 5.1 `count` Meta-Argument

`count` creates a specified number of identical/indexed instances addressed by position (`[0]`, `[1]`, ...).

Example:

```hcl
resource "random_string" "backend_suffix" {
  count   = 2
  length  = 6
  special = false
  upper   = false
}

resource "aws_s3_bucket" "backend_test" {
  count  = 2
  bucket = "test-backend-${random_string.backend_suffix[count.index].result}"
}
```

**Watchout:** Removing an item from the start or middle of a list tied to `count.index` shifts indices and can cause Terraform to recreate remaining resources.

### 5.2 `for_each` with a Map of Objects (`variables.tf` & `main.tf`)

`for_each` keys each instance by a unique string key (`each.key`) and exposes the entry's value via `each.value`.

Example in `variables.tf`:

```hcl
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
```

Example in `main.tf`:

```hcl
resource "aws_s3_bucket" "uat" {
  for_each = var.uat_buckets

  bucket = "${each.value.name_part}-${random_string.uat_suffix[each.key].result}"

  tags = {
    Environment = "uat"
    Purpose     = each.value.purpose
  }
}
```

### 5.3 `depends_on` Meta-Argument

Use `depends_on` when one resource must wait for another during creation (and be destroyed before it during `terraform destroy`) even without a direct attribute reference.

Example:

```hcl
resource "aws_s3_bucket" "consumer" {
  bucket = "my-consumer-bucket-${random_string.uat_suffix["logs"].result}"

  depends_on = [
    aws_s3_bucket.uat
  ]
}
```

### 5.4 `lifecycle` Meta-Argument (`prevent_destroy`)

`lifecycle` customizes resource replacement and deletion behavior in Terraform.

Example:

```hcl
resource "aws_s3_bucket" "protected" {
  bucket = "my-protected-bucket-${random_string.uat_suffix["backups"].result}"

  lifecycle {
    prevent_destroy = false
  }
}
```

**Important distinction:** `prevent_destroy = true` blocks Terraform from planning destruction, but does not block manual deletion in the AWS Console; if deleted manually, the next `terraform plan` detects drift and plans to recreate the resource.

### 5.5 `for` Expressions, `values()`, and Splat Expressions (`[*]`) (`outputs.tf`)

- Splat `[*]` on a `count` resource (list/tuple): `aws_s3_bucket.backend_test[*].bucket`
- `for` expression building a map from a `for_each` resource:

```hcl
output "uat_bucket_map" {
  description = "Map of UAT bucket key to bucket name using a for expression"
  value = {
    for k, b in aws_s3_bucket.uat :
    k => b.bucket
  }
}
```

- Combining `values()` with `[*]` on a `for_each` map: `values(aws_s3_bucket.uat)[*].bucket` (because `aws_s3_bucket.uat[*].bucket` fails directly on a keyed object/map).

### 5.6 Remote Backend – `backend.tf`

- S3 bucket: `terraform-state-bucket-demo19-469117052106-us-east-1-an`
- State file key: `dev/terraform.tfstate` (use a distinct key per day/project to avoid state collisions)
- AWS region: `us-east-1`
- State locking: `use_lockfile = true`
- Encryption: `encrypt = true`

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
              AWS & Random Providers
                          |
              S3 Buckets & Random Suffixes
                          |
                       outputs.tf
                          |
                  Terraform Outputs
```

Remote state and state locking are handled via `backend.tf` in `us-east-1`.

## 7. Terraform Commands

Run these commands from the `day-8` directory.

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

Set `prevent_destroy = false` (or remove `prevent_destroy`) before destroying protected test resources, and clean up temporary buckets when done practicing.

## 8. Security & Safety Considerations

- Never commit AWS credentials, `.terraform/`, `.tfstate`, `.tfstate.backup`, plan files, or secret `.tfvars` files to GitHub.
- Commit `.tf` files, `README.md`, and `.terraform.lock.hcl`.
- Keep the remote S3 state bucket private and use separate state keys across exercises.
- Review `terraform plan` carefully before running `terraform apply` or `terraform destroy`.

## 9. What I Learned

- How `count` and `for_each` differ in state addressing and index shifting behavior.
- How `map(object)` variables pair cleanly with `each.key` and `each.value`.
- When to use `depends_on` vs. implicit attribute references.
- How `lifecycle` guards against Terraform destroys and how drift works after manual changes.
- How `for` expressions, `values()`, and splat expressions (`[*]`) work on lists vs. maps.

## 10. Next Learning Goal

Continue Day-08 / Day-09 practice with:
- Additional `lifecycle` meta-arguments (`create_before_destroy`, `ignore_changes`).
- Multiple provider configurations and the `provider` meta-argument (`alias`).
- Provisioners (understanding why they are a last resort) and independent hands-on challenges.

---

**Learning Repository:** Terraform – Day-wise Learning

**Day:** 08

**Focus:** Meta-Arguments (`count`, `for_each`, `depends_on`, `lifecycle`), `for` Expressions, Splat Expressions, and Variables.
```