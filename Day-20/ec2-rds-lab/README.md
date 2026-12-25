
```markdown
# Day 20: Modular EC2 + RDS Lab (Terraform on AWS)

A hands-on Terraform lab that provisions an **EC2 application instance** and an **RDS PostgreSQL database** in AWS (`us-east-1`) using local custom modules (`network`, `ec2`, and `rds`). It dynamically reads your account's **default VPC**, **default subnets**, and the latest **Ubuntu 22.04 LTS AMI** via `data` sources—no hardcoded IDs required.

---

## 📁 Project Structure

```text
ec2-rds-lab/
├── main.tf
├── variables.tf
├── outputs.tf
├── backend.tf          # Optional: remote state configuration
├── provider.tf         # Optional: if split out from main.tf
├── versions.tf         # Optional: Terraform & AWS provider constraints
└── modules/
    ├── network/
    │   ├── main.tf     # EC2 & RDS security groups
    │   ├── variables.tf
    │   └── outputs.tf
    ├── ec2/
    │   ├── main.tf     # IAM role/profile for SSM + EC2 instance
    │   ├── variables.tf
    │   └── outputs.tf
    └── rds/
        ├── main.tf     # DB subnet group + RDS PostgreSQL instance
        ├── variables.tf
        └── outputs.tf
```

---

## 🏗️ Architecture & Security Highlights

- **VPC & Subnets (Data Sources):**
  - Uses `data.aws_vpc.default` and `data.aws_subnets.default` (`default-for-az = true`).
  - RDS requires **at least 2 subnets in different Availability Zones** (satisfied by the default VPC subnets in `us-east-1`).
- **Network Security (`modules/network`):**
  - `lab-ec2-rds-ec2-sg`: Allows outbound traffic; no inbound SSH port `22` exposed.
  - `lab-ec2-rds-rds-sg`: Allows TCP port `5432` **only** from `lab-ec2-rds-ec2-sg`.
- **Compute (`modules/ec2`):**
  - Latest Canonical Ubuntu 22.04 (`ubuntu-jammy-22.04-amd64-server-*`) via `data.aws_ami.ubuntu`.
  - Attaches an IAM Instance Profile with `AmazonSSMManagedInstanceCore` for keyless access via **AWS Systems Manager (SSM) Session Manager**.
  - Enforces IMDSv2 (`http_tokens = "required"`).
- **Database (`modules/rds`):**
  - PostgreSQL `16.4` on `db.t3.micro` (20 GB encrypted storage).
  - `publicly_accessible = false`.
  - `manage_master_user_password = true` (AWS Secrets Manager automatically generates and stores the master password).
  - `skip_final_snapshot = true` *(lab convenience only—set to `false` with `final_snapshot_identifier` in production)*.

---

## ⚙️ Prerequisites

1. **AWS CLI** configured for your target account and `us-east-1`:
   ```bash
   aws sts get-caller-identity
   ```
2. **Terraform** `>= 1.3` installed:
   ```bash
   terraform version
   ```
3. An existing **default VPC** with at least 2 default subnets in different AZs in `us-east-1`.

---

## 🔧 Root Input Variables

All `var.*` references inside the `module` blocks in root `main.tf` read from the **root `variables.tf`**, and pass values down into each child module's own `variables.tf`.

| Variable | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `aws_region` | `string` | `"us-east-1"` | Target AWS region |
| `name` | `string` | `"lab-ec2-rds"` | Resource naming prefix |
| `instance_type` | `string` | `"t3.micro"` | EC2 instance type |
| `db_name` | `string` | `"appdb"` | Initial PostgreSQL database name |
| `db_username` | `string` | `"appuser"` | RDS master username |
| `db_port` | `number` | `5432` | PostgreSQL port |

> **Note:** `vpc_id`, `private_subnet_ids`, and `ami_id` are resolved automatically via `data` blocks in root `main.tf` and should **not** be left as required (defaultless) variables in root `variables.tf`.

---

## 🚀 Usage

### 1. Navigate to the Lab Directory
```bash
cd Day-20/ec2-rds-lab
```

### 2. Initialize, Format, and Validate
```bash
terraform init
terraform fmt -recursive
terraform validate
```

### 3. Review the Plan
```bash
terraform plan
```

### 4. Apply
```bash
terraform apply
```
*(RDS provisioning typically takes 5–10 minutes.)*

### 5. Inspect Outputs
```bash
terraform output
```

Expected outputs:
- `ec2_instance_id` – ID of the app EC2 instance
- `ec2_private_ip` – Private IP of the EC2 instance
- `rds_endpoint` – RDS PostgreSQL endpoint address
- `rds_secret_arn` – ARN of the AWS Secrets Manager secret holding the RDS master password

---

## ✅ Verification

1. **Connect to the EC2 instance via SSM** (no SSH key or open port `22` needed):
   ```bash
   aws ssm start-session --region us-east-1 --target "$(terraform output -raw ec2_instance_id)"
   ```
2. **Test database reachability** from inside the EC2 session:
   ```bash
   nc -zv <rds_endpoint> 5432
   ```
   *(If `nc` is not installed, run `sudo apt-get update && sudo apt-get install -y netcat-openbsd`.)*

3. **Retrieve the RDS master password** (if testing `psql` login):
   ```bash
   aws secretsmanager get-secret-value \
     --region us-east-1 \
     --secret-id "$(terraform output -raw rds_secret_arn)" \
     --query SecretString --output text
   ```

---

## 🧹 Cleanup

Always destroy the lab when finished to avoid ongoing RDS and EC2 charges:

```bash
terraform destroy
```

Confirm with `yes` when prompted.

---

## ⚠️ Common Gotchas

- **`No declaration found for "var.db_port"` inside `modules/network`:** Each child module has isolated variable scope. Declare `variable "db_port"` in `modules/network/variables.tf` as well as in root `variables.tf`.
- **`Reference to undeclared resource "aws_instance.this"`:** Ensure the resource name inside `modules/ec2/main.tf` matches the name referenced in `modules/ec2/outputs.tf`.
- **`terraform plan` prompts for `var.vpc_id` / `var.private_subnet_ids` / `var.ami_id`:** Delete those three blocks from root `variables.tf` once you switch root `main.tf` to use `data.aws_vpc.default`, `data.aws_subnets.default`, and `data.aws_ami.ubuntu`.
- **Default subnets are public-oriented:** Keep `publicly_accessible = false` on RDS. For production workloads, replace the default VPC data sources with dedicated private subnets in a custom VPC module (with a NAT Gateway or VPC endpoints for SSM).
```