```markdown
# Day 24: High Available / Scalable Infrastructure Deployment (Mini Project 10)

A hands-on Terraform lab that deploys a containerized Django application (`itsbaivab/django-app`) on AWS (`us-east-1`) across multiple Availability Zones using an **Application Load Balancer (ALB)**, **Auto Scaling Group (ASG)**, **private EC2 instances**, and **AWS Systems Manager (SSM) Session Manager** (no SSH key pairs or open port `22`).

---

## 🎯 Key Features & Architecture Updates

- **Multi-AZ High Availability:** VPC (`10.0.0.0/16`) with 2 public subnets (`10.0.1.0/24`, `10.0.2.0/24`) and 2 private subnets (`10.0.11.0/24`, `10.0.12.0/24`) across `us-east-1a` and `us-east-1b`.
- **Keyless Admin Access:** IAM Instance Profile with `AmazonSSMManagedInstanceCore`; `allow_ssh` security group removed.
- **Aligned Port Wiring:** ALB target group (`aws_lb_target_group.app_tg`) listens on port `80`, `app_sg` allows TCP `80` only from `alb_sg`, and Docker maps `0.0.0.0:80->8000/tcp`.
- **Target Tracking Auto Scaling:** ASG (`min: 1`, `desired: 2`, `max: 5`) uses `TargetTrackingScaling` at **50% average CPU** (avoiding conflicting simple-scaling policies).
- **Zero-Drift Replacements:** Launch template uses `update_default_version = true` and `create_before_destroy = true`, paired with a rolling `instance_refresh` block on `app_asg`.
- **Remote State & Locking:** S3 backend with `use_lockfile = true` and `encrypt = true`.

```text
Internet → ALB (Public, :80) → EC2 Instances (Private, :80 → 8000) → NAT Gateways → Internet
                                        ↓
                          Django Docker App + SSM Agent
```

---

## 📁 Project Structure

```text
code/
├── backend.tf           # S3 remote state + native lockfile (use_lockfile = true)
├── main.tf              # Provider & Terraform configuration
├── variables.tf         # Input variables (region, CIDRs, ASG sizing, AMI)
├── outputs.tf           # Output values (load_balancer_dns, load_balancer_arn)
├── vpc.tf               # VPC, IGW, subnets, per-AZ route tables, EIPs, NAT Gateways
├── security_groups.tf   # alb_sg (80/443) and app_sg (80 from alb_sg only)
├── alb.tf               # aws_lb.app_alb, aws_lb_target_group.app_tg (:80), listener
├── asg.tf               # SSM IAM role/profile, launch template, ASG, 50% CPU policy
├── s3.tf                # Optional S3 bucket
└── scripts/
    └── user_data.sh     # Installs Docker on Ubuntu & runs itsbaivab/django-app
```

---

## 🚀 Quick Start

### Prerequisites

- AWS CLI configured for `us-east-1` (`aws sts get-caller-identity`)
- Terraform `>= 1.3` (for S3 `use_lockfile = true` support)
- Existing S3 state bucket in `us-east-1`

### Deploy

```bash
cd code/
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

### Verify & Access

```bash
# 1. Check ALB DNS
terraform output load_balancer_dns

# 2. Verify target health across AZs
TG_ARN=$(aws elbv2 describe-target-groups --region us-east-1 --names app-tg --query 'TargetGroups[0].TargetGroupArn' --output text)
aws elbv2 describe-target-health --region us-east-1 --target-group-arn "$TG_ARN" --output table

# 3. Connect to a private instance via SSM (no SSH)
aws ssm start-session --region us-east-1 --target <instance-id>
```

### Cleanup

```bash
terraform destroy
```

---

## 💰 Cost Notes (`us-east-1`)

Hourly baseline pricing in `us-east-1` (excluding data transfer and LCUs):
- **NAT Gateways:** `$0.045/hr` per gateway (~`$32.85/mo` for 1 zonal NAT, ~`$65.70/mo` for 2 HA NAT Gateways, plus `$0.045/GB` processed).
- **ALB:** `$0.0225/hr` (~`$16.43/mo`) plus `$0.008/LCU-hr` (and public IPv4 charges per zone).
- **EC2 (`t3.micro`):** Variable by instance count and ASG scaling; lab runs can cut NAT spend by switching `vpc.tf` to a single zonal NAT Gateway.

---

## 🛠️ Troubleshooting

- **502 Bad Gateway / Unhealthy Targets:** Confirm `app_sg` allows TCP `80` from `alb_sg`, `app_tg.port = 80`, and `docker ps` shows `0.0.0.0:80->8000/tcp`. Inspect `/var/log/cloud-init-output.log` via SSM if Docker is missing.
- **Single-AZ churn (`us-east-1a` vs `us-east-1b`):** Check `aws autoscaling describe-scaling-activities --region us-east-1 --auto-scaling-group-name app-asg` and raise `health_check_grace_period` if container pulls exceed 300s.
- **S3 State Lock (`HTTP 412 PreconditionFailed`):** Confirm no other Terraform run is active, back up `terraform.tfstate`, run `terraform force-unlock -force <LOCK_ID>`, and retry.

---

**Status**: ✅ Lab-Verified HA Architecture (SSM + Rolling Refresh) | **Updated**: December 29, 2026
```