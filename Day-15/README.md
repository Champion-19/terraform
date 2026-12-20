```markdown
# Day 15: Multi-Region AWS VPC Peering with SSM Session Manager

## Overview

This project implements a cross-region **AWS VPC Peering** topology between **Primary (`us-east-1`)** and **Secondary (`us-west-2`)** using Terraform, while replacing SSH key pairs (`.pem`) and inbound TCP port 22 with **AWS Systems Manager (SSM) Session Manager**. Both EC2 instances run Amazon Linux 2 with Apache (`httpd`), IMDSv2 enforced, and bidirectional routing so each instance can verify private-IP `ping` and `curl` traffic across regions.

---

## Architecture & Traffic Flow

```text
┌─────────────────────────────────────────────┐           ┌─────────────────────────────────────────────┐
│          Primary VPC (us-east-1)            │           │         Secondary VPC (us-west-2)           │
│          CIDR: 10.0.0.0/16                  │           │         CIDR: 10.1.0.0/16                   │
│                                             │           │                                             │
│  ┌───────────────────────────────────────┐  │           │  ┌───────────────────────────────────────┐  │
│  │ Public Subnet: 10.0.1.0/24 (us-east-1a)│  │           │  │ Public Subnet: 10.1.1.0/24 (us-west-2a)│  │
│  │  ┌─────────────────────────────────┐  │  │           │  │  ┌─────────────────────────────────┐  │  │
│  │  │ EC2 Instance (primary)          │  │  │           │  │  │ EC2 Instance (secondary)        │  │  │
│  │  │ • Private IP: 10.0.1.x          │  │  │           │  │  │ • Private IP: 10.1.1.x          │  │  │
│  │  │ • IAM Profile: primary_ssm      │  │  │           │  │  │ • IAM Profile: secondary_ssm    │  │  │
│  │  │ • IMDSv2 required               │  │  │           │  │  │ • IMDSv2 required               │  │  │
│  │  │ • Apache httpd (port 80)        │  │  │           │  │  │ • Apache httpd (port 80)        │  │  │
│  │  └─────────────────────────────────┘  │  │           │  │  └─────────────────────────────────┘  │  │
│  └───────────────────────────────────────┘  │           │  └───────────────────────────────────────┘  │
│                                             │           │                                             │
│  Internet Gateway (0.0.0.0/0)               │           │  Internet Gateway (0.0.0.0/0)               │
└──────────────────────┬──────────────────────┘           └──────────────────────┬──────────────────────┘
                       │                                                         │
                       └────────────────── Cross-Region VPC Peering ──────────────┘
                                        (pcx-..., auto_accept=false requester,
                                         accepted via aws.west / secondary)
```

### How Access & Routing Work Separately
1. **Control-plane shell access (SSM Session Manager):** You do not SSH from your laptop into port 22. `amazon-ssm-agent` inside each EC2 instance uses temporary STS credentials delivered via the IAM instance profile (`AmazonSSMManagedInstanceCore`) to establish an outbound TLS session to AWS SSM endpoints.
2. **Data-plane east-west traffic (VPC Peering):** Once inside an SSM shell on one instance, `ping` and `curl` target the peer instance's **private IP** (`10.1.1.x` or `10.0.1.x`). Subnet route tables forward peer-CIDR packets across the peering connection (`pcx-...`), and security groups permit the cross-VPC traffic.

---

## Repository Structure & File Responsibilities

| File | Role | Key Details |
|---|---|---|
| `versions.tf` | Terraform & provider version constraints | Single `terraform` block (`required_version >= 1.6.0`, `hashicorp/aws ~> 6.0`, `hashicorp/random ~> 3.0`) |
| `provider.tf` | Provider instances & region aliases | Default `aws` + aliases (`primary` / `west` / `secondary` depending on active migration step) |
| `backend.tf` | Shared remote state backend | S3 bucket `terraform-state-bucket-demo19-469117052106-us-east-1-an`, `encrypt = true`, `use_lockfile = true` |
| `locals.tf` | Derived config & scripts | CIDRs, AZs, `name_prefix`, merged tags, and `user_data` Apache bootstrap scripts |
| `data.tf` | Read-only lookups | `aws_caller_identity` and regional Amazon Linux 2 AMI queries |
| `variables.tf` | Input parameters | `primary_region`, `secondary_region`, `instance_type`, `tags` |
| `main.tf` | Core infrastructure | IAM role/instance profiles, VPCs, subnets, IGWs, route tables, SGs, EC2 instances, peering requester/accepter, routes |
| `outputs.tf` | Deployment outputs | Peering connection ID and primary/secondary instance ID, public IP, and private IP |

### Why `locals.tf` and `data.tf` Are Separate
Terraform merges all `.tf` files in a module at parse time, so splitting them is an engineering choice rather than a syntax rule:
- **`data.tf`** separates read-only account/AMI queries from mutating infrastructure so diffs clearly show external dependencies.
- **`locals.tf`** centralizes CIDRs, AZ derivations, tag merging, and `user_data` HTML so primary and secondary blocks do not duplicate literals.

---

## IAM Instance Profile vs. IAM Role

- **IAM Role (`aws_iam_role.ssm_ec2`)** defines the trust policy (`ec2.amazonaws.com` + `sts:AssumeRole`) and permission attachments (`AmazonSSMManagedInstanceCore`).
- **IAM Instance Profile (`aws_iam_instance_profile`)** is the EC2-specific wrapper that binds one role to an instance so IMDS can vend short-lived, auto-rotating credentials.
- Roles are global in IAM, while regional provider aliases (`aws` / `aws.west` / `aws.secondary`) keep instance profile creation aligned with each target region.

---

## Prerequisites

- AWS CLI authenticated to account `469117052106`
- AWS Session Manager plugin installed locally (`session-manager-plugin`)
- Terraform CLI (`>= 1.6.0`) with S3 native lockfile support (`use_lockfile = true`)

---

## Setup, State Isolation, and Deployment

Because `backend.tf` is shared across labs and defaults to `key = "dev/terraform.tfstate"`, isolate Day 15 state with `-reconfigure` and a dedicated key:

```bash
cd day-15

terraform init -reconfigure \
  -backend-config="key=day-15/terraform.tfstate" \
  -backend-config="region=us-east-1"

terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

---

## Verification Steps

### 1. Read Outputs
```bash
terraform output
```

### 2. Primary (`us-east-1`) -> Secondary (`us-west-2`)
```bash
aws ssm start-session --target <PRIMARY_INSTANCE_ID> --region us-east-1
```
Inside the session:
```bash
ping -c 3 <SECONDARY_PRIVATE_IP>
curl -i http://<SECONDARY_PRIVATE_IP>
```

### 3. Secondary (`us-west-2`) -> Primary (`us-east-1`)
```bash
aws ssm start-session --target <SECONDARY_INSTANCE_ID> --region us-west-2
```
Inside the session:
```bash
ping -c 3 <PRIMARY_PRIVATE_IP>
curl -i http://<PRIMARY_PRIVATE_IP>
```

*(If `curl` returns connection refused right after `apply`, wait 1–2 minutes for `user_data` to finish installing and starting `httpd`.)*

---

## Troubleshooting & Operational Gotchas

1. **Duplicate `required_providers` blocks:** Keep `terraform { required_providers { ... } }` strictly in `versions.tf`; keep only `provider` blocks in `provider.tf`.
2. **Stale provider alias in state (`aws.west` vs. `aws.secondary`):** Terraform state stores the provider alias that created each resource. Renaming an alias in HCL without tearing down or migrating matching state entries fails with `Provider configuration not present`. Restore the old alias temporarily to destroy/reconcile, then switch.
3. **Unaliased default provider fallback:** If any resource or `data` block omits `provider = ...`, Terraform requires an unaliased `provider "aws"` block with a non-empty region.
4. **Empty `terraform state list` surprise:** Always verify you are on the expected S3 `key` and workspace before running `destroy`.
5. **Non-transitive peering:** `VPC A <-> VPC B` and `VPC B <-> VPC C` does not route `VPC A <-> VPC C`.
6. **Security group scope:** The lab's broad TCP ingress rule from the peer VPC is convenient for experimentation; restrict it to port `80` (or explicit application ports) for persistent environments.

---

## Cost & Cleanup

Cross-region EC2 instances and inter-region data transfer accrue charges while running. Destroy all Day 15 resources when finished:

```bash
terraform destroy
```
```