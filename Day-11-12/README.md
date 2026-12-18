```markdown
# Day 11–12 – Industry-Core Terraform Functions (`locals.tf`)

## 1. Overview

This module documents the practical Terraform built-in functions used in day-to-day AWS infrastructure work, centered on a focused `locals` block covering naming, tagging, safe map lookups, collection cleanup, and JSON policy/query encoding.

Instead of memorizing every function in Terraform's catalog, the goal here is to standardize the small set of functions that prevent drift, avoid missing-key errors, and keep `for_each` inputs clean.

## 2. Learning Objectives

- Normalize human-readable project names into lowercase hyphenated slugs with `lower()` and `replace()`.
- Combine baseline and environment-specific tag maps deterministically with `merge()`.
- Read environment maps safely using `lookup()` with an explicit fallback default.
- Parse delimited port strings into deduplicated `for_each`-ready sets using `split()` and `toset()`.
- Serialize structured query/policy objects into valid JSON strings with `jsonencode()`.

## 3. Project Structure

```text
day11-12/
│
├── .terraform/
├── backend.tf
├── versions.tf
├── provider.tf
├── variables.tf
├── locals.tf
├── main.tf
├── outputs.tf
└── README.md
```

### File Description

| File | Purpose |
|---|---|
| `backend.tf` | Configures remote state storage and locking (e.g., S3 backend in `us-east-1` with a `day11-12/` key). |
| `versions.tf` | Declares Terraform (`>= 1.11.0`) and provider version constraints (`hashicorp/aws`, `hashicorp/random`). |
| `provider.tf` | Configures the AWS provider region and default settings. |
| `variables.tf` | Declares `project_name`, `default_tags`, `environment_tags`, `environment`, `instance_sizes`, and `allowed_ports`. |
| `locals.tf` | Computes `project_slug`, `common_tags`, `instance_size`, `port_list`, and `resource_query`. |
| `main.tf` | Consumes the locals in AWS resources (such as resource groups, security groups, or EC2 instances). |
| `outputs.tf` | Exposes computed slugs, merged tags, and resolved instance sizes for inspection. |
| `README.md` | Documents the function patterns, gotchas, workflow commands, and cleanup notes. |

## 4. `locals` Breakdown

| Local Value | Expression | Role |
|---|---|---|
| `project_slug` | `lower(replace(var.project_name, " ", "-"))` | Converts spaces to hyphens and lowercases names (e.g., `"Project ALPHA"` -> `"project-alpha"`). |
| `common_tags` | `merge(var.default_tags, var.environment_tags)` | Merges base tags with environment overrides (later maps win on key collisions). |
| `instance_size` | `lookup(var.instance_sizes, var.environment, "t3.micro")` | Looks up the environment's instance type; falls back to `"t3.micro"` if absent. |
| `port_list` | `toset(split(",", var.allowed_ports))` | Splits CSV ports into a deduplicated set suitable for `for_each` / `dynamic` blocks. |
| `resource_query` | `jsonencode({ ... })` | Encodes a structured resource-query object into a JSON string without manual escaping. |

## 5. Terraform Concepts Learned

### 5.1 String Normalization (`lower`, `replace`)

```hcl
project_slug = lower(replace(var.project_name, " ", "-"))
```

Useful for consistent tags and identifiers, though S3 bucket names still need uniqueness/length checks (such as a `random_id` suffix) to avoid collisions.

### 5.2 Tag Merging (`merge`)

```hcl
common_tags = merge(var.default_tags, var.environment_tags)
```

Keep key casing consistent across maps so you don't end up with duplicate-looking keys in AWS tags.

### 5.3 Safe Map Lookups (`lookup`)

```hcl
instance_size = lookup(var.instance_sizes, var.environment, "t3.micro")
```

Use `lookup()` when a fallback is intentional; use direct map indexing (`var.instance_sizes[var.environment]`) when a missing key should fail fast.

### 5.4 Deduplicated Sets for `for_each` (`split`, `toset`)

```hcl
port_list = toset(split(",", var.allowed_ports))
```

Sets remove duplicates and discard positional ordering, so avoid indexing them with `[0]`.

### 5.5 Structured JSON Encoding (`jsonencode`)

```hcl
resource_query = jsonencode({
  ResourceTypeFilters = ["AWS::AllSupported"]
  TagFilters = [{
    Key    = "Project"
    Values = [local.project_slug]
  }]
})
```

Prefer `jsonencode()` over hand-written heredoc JSON strings to prevent quote and trailing-comma mistakes.

## 6. Terraform Workflow Flow

```text
                Input Variables (variables.tf)
                              |
                              v
               locals.tf (Core Functions)
        -----------------------------------------
        |         |          |          |       |
   project_slug common_tags instance_size port_list resource_query
        |         |          |          |       |
        -----------------------------------------
                              |
                              v
                 AWS Resources (main.tf)
                              |
                              v
                  Outputs (outputs.tf)
```

## 7. Terraform Commands

Run these commands from the `day11-12` directory.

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

### Step 4: Preview Changes

```bash
terraform plan
```

### Step 5: Apply Changes (When Testing)

```bash
terraform apply
```

### Step 6: Inspect Outputs

```bash
terraform output
```

### Step 7: Destroy Test Resources

```bash
terraform destroy
```

## 8. Security & Cost Safety Considerations

- Avoid putting `timestamp()` in resource names or tags, as it triggers perpetual diffs and replacements.
- Do not store plaintext secrets in committed JSON files or unencrypted Terraform state.
- Never commit `.terraform/`, `.tfstate`, `.tfstate.backup`, plan files, or secret `.tfvars` files.
- Destroy temporary EC2, VPC, or Secrets Manager test resources after verifying plans and applies.

## 9. What I Learned

- Which built-in functions carry most of the weight in real Terraform modules (`merge`, `lookup`, `toset`, `split`, `jsonencode`).
- Why `toset()` pairs naturally with `for_each` while removing duplicate entries.
- How `jsonencode()` keeps nested filter/policy structures readable and syntactically valid.

## 10. Next Learning Goal

Move on to **Day 13 – Terraform Workspaces** to compare workspace-based state isolation against separate state backends/directories for `dev`, `uat`, and `prod`.

---

**Learning Repository:** Terraform – Day-wise Learning

**Module:** Day 11–12

**Focus:** Industry-Core Functions in `locals.tf` (`lower`, `replace`, `merge`, `lookup`, `split`, `toset`, `jsonencode`).
```