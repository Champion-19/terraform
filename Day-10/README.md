```markdown
# Day 10 – Terraform Dynamic Blocks, Conditional Expressions & Splat Expressions

## 1. Overview

In Day-10, I practiced Terraform conditional expressions, `dynamic` blocks, `locals`, and splat expressions to build environment-aware AWS EC2 and security group configurations in `us-east-1`.

I worked with ternary conditionals (`condition ? true_val : false_val`) for instance sizing and feature flags, `dynamic "ingress"` with `for_each` over a list of rule objects, and outputs referencing `count`-indexed instances—including catching and fixing missing `vpc_security_group_ids` attachment and boolean vs. IP output attributes.

The main objective was to reduce repetitive security group blocks, express environment differences explicitly, and verify that EC2 instances actually receive the intended security group and outputs.

## 2. Learning Objectives

- Use conditional expressions (`condition ? true_val : false_val`) for environment-specific sizing, flags, and `locals`.
- Replace repeated security group `ingress` blocks with `dynamic "ingress"` and `for_each = var.ingress_rules`.
- Attach security groups to EC2 instances via `vpc_security_group_ids` so rules take effect on the instance.
- Distinguish `associate_public_ip_address` (boolean) from `public_ip` (IP address) in outputs.
- Apply splat expressions (`[*]`) cleanly on `count`-based resources and understand why `values()` / `for` expressions are needed on `for_each` maps.

## 3. Project Structure

```text
day-10/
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
| `backend.tf` | Configures the S3 remote backend and state locking for the `day-10` state key in `us-east-1`. |
| `versions.tf` | Sets Terraform (`>= 1.11.0`) and provider version constraints (`hashicorp/aws` `~> 6.0`, `hashicorp/random` `~> 3.0`). |
| `provider.tf` | Configures the AWS provider for `us-east-1`. |
| `variables.tf` | Defines `environment`, `aws_region`, `instance_count`, `instance_type`, `instance_public_ip`, and `ingress_rules`. |
| `locals.tf` | Holds environment-derived lists (`all_instance_type`, `all_instance_public_ip`) and shared naming/tagging helpers. |
| `main.tf` | Declares `data.aws_ami.amazon_linux`, `aws_security_group.example` (`dynamic "ingress"`), and `aws_instance.conditional_example`. |
| `outputs.tf` | Exports instance public IPs (`[*]`), instance type lists, and security group details. |
| `README.md` | Documents the Day-10 project, expression patterns, troubleshooting notes, and cleanup commands. |

## 4. Resources & Data Sources in Exercises

| Type | Terraform Identifier | Purpose |
|---|---|---|
| AMI Data Source | `data.aws_ami.amazon_linux` | Looks up the latest matching Amazon Linux 2 AMI in `us-east-1`. |
| Security Group | `aws_security_group.example` | Generates ingress rules dynamically (e.g., ports `22` and `80`) and egress rules. |
| EC2 Instances | `aws_instance.conditional_example` | Launches `count = var.instance_count` instances attached to `aws_security_group.example`. |

## 5. Terraform Concepts Learned

### 5.1 Conditional Expressions

Evaluates a boolean condition and returns one of two values (`condition ? true_val : false_val`).

Example:

```hcl
instance_type = var.environment == "dev" ? "t3.micro" : "t3.small"
```

**Watchout:** Keep complex multi-branch logic in `locals` or input validation rather than stacking deeply nested ternaries, and always pass unquoted resource/data references (e.g., `ami = data.aws_ami.amazon_linux.id`).

### 5.2 Dynamic Blocks (`dynamic "ingress"`)

Generates repeated nested blocks from a list or map of objects without copy-pasting blocks.

Example:

```hcl
resource "aws_security_group" "example" {
  name        = "example-sg-${var.environment}"
  description = "Example security group for ${var.environment} environment"

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
      description = "Ingress rule for ${var.environment} environment"
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

**Attachment check:** A security group with dynamic rules only protects the EC2 instance when `vpc_security_group_ids = [aws_security_group.example.id]` is set on `aws_instance.conditional_example`.

### 5.3 Splat Expressions (`[*]`) & Outputs

- Use `[*]` on `count`-indexed resources (preferred over legacy `.*`):

```hcl
output "instance_public_ip" {
  description = "Public IP addresses of the EC2 instances"
  value       = aws_instance.conditional_example[*].public_ip
}
```

- Remember `associate_public_ip_address` is a boolean (`true`/`false`), whereas `public_ip` returns the IPv4 address.
- For `for_each` maps, use `values(resource)[*].attr` or a `for` expression (`{ for k, r in resource : k => r.attr }`).

## 6. Terraform Workflow Flow

```text
                Terraform Configuration
                          |
       -----------------------------------------
       |          |          |                 |
    main.tf   variables.tf locals.tf       provider.tf
       |          |          |                 |
       -----------------------------------------
                          |
                AWS Provider (us-east-1)
                          |
          -------------------------------------
          |                                   |
   aws_security_group                  aws_instance
  (dynamic "ingress")             (vpc_security_group_ids)
          |                                   |
          -------------------------------------
                          |
                       outputs.tf
                          |
                  Terraform Outputs
```

Remote state and locking are configured via `backend.tf` using a dedicated Day-10 key.

## 7. Terraform Commands

Run these commands from the `day-10` directory.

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

## 8. Security & Cost Safety Considerations

- Restrict SSH (`22`) CIDRs instead of leaving `0.0.0.0/0` open in shared or non-demo environments.
- Never commit AWS credentials, `.terraform/`, `.tfstate`, `.tfstate.backup`, plan files, or secret `.tfvars` files to GitHub.
- Destroy EC2 test instances after verifying security group attachment and outputs so charges do not accumulate in `us-east-1`.

## 9. What I Learned

- Why unquoted attribute references are required for `ami` and other resource arguments.
- How to wire `dynamic "ingress"` to `aws_instance` via `vpc_security_group_ids`.
- How to pick the right output attribute (`public_ip` vs. `associate_public_ip_address`) and expression (`[*]` vs. `for` / `values()`).

## 10. Next Learning Goal

Continue to **Day 11** to explore:
- Terraform built-in functions (string, collection, encoding, and date/time functions).
- Reusable modules and clean input/output contracts.
- Combining functions with `locals` and validation blocks.

---

**Learning Repository:** Terraform – Day-wise Learning

**Day:** 10

**Focus:** Conditional Expressions, `dynamic` Blocks, Splat Expressions, and Security Group Attachment.
```