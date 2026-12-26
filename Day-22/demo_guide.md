# 🚀 Day 22: RDS Database & Modular Terraform (Mini Project 8)

## 📋 Project Overview

This project demonstrates deploying a Flask web application connected to an AWS RDS MySQL database using Terraform and a modular architecture.

The application runs on an Ubuntu EC2 instance. Database credentials are generated automatically, stored in AWS Secrets Manager, and retrieved by the application at runtime using an IAM instance role.

### Key Learning Objectives

1. **Modular Terraform:** Organizing infrastructure into reusable modules: `vpc`, `ec2`, `rds`, `security_groups`, and `secrets`.
2. **Secret Management:** Generating a secure database password using Terraform's Random provider and storing it in AWS Secrets Manager.
3. **IAM Roles:** Allowing EC2 to retrieve a specific secret without storing AWS access keys on the instance.
4. **Secure Networking:** Placing RDS in private subnets and allowing MySQL access only from the web server security group.
5. **Automated Bootstrapping:** Using EC2 `user_data` to install dependencies, configure the Flask application, and create a systemd service.
6. **Application Integration:** Connecting a real Flask application to RDS and saving/retrieving messages.

---

## 🏗️ Architecture

### Infrastructure Components

| Component | Specification | Description |
|---|---|---|
| VPC | `10.0.0.0/16` | Custom AWS network |
| Public Subnet | `10.0.1.0/24` | Hosts the EC2 web server |
| Private Subnets | `10.0.2.0/24`, `10.0.3.0/24` | Host the RDS database subnet group |
| EC2 | `t3.micro`, Ubuntu 22.04 | Runs the Flask application |
| RDS | `db.t3.micro`, MySQL 8.0 | Managed relational database |
| Secrets Manager | Standard secret | Stores generated database credentials |
| IAM Role | EC2 service role | Grants access to the database secret |

### Architecture Diagram

```text
                         Internet
                            |
                            |
                     Internet Gateway
                            |
                            |
                 VPC (10.0.0.0/16)
                            |
              +-------------+-------------+
              |                           |
       Public Subnet                Private Subnets
       10.0.1.0/24             10.0.2.0/24, 10.0.3.0/24
              |                           |
       +--------------+           +----------------+
       | EC2 Instance |           |   RDS MySQL    |
       |              |           |                |
       | Flask App    |---------->| Database       |
       | Ubuntu 22.04 |           | Port 3306      |
       +--------------+           +----------------+
              |
              |
       IAM Instance Profile
              |
              |
       AWS Secrets Manager
              |
              |
       Database Credentials
```

The EC2 instance is publicly accessible for the demo, while RDS remains in private subnets.

---

## 👨‍💻 Code Walkthrough

### 1. Generating the Database Password

File: `modules/secrets/main.tf`

We generate a random password instead of asking the user to hardcode one.

```hcl
resource "random_password" "db_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}
```

**What is happening?**

- `random_password` generates a password.
- `length = 16` specifies the password length.
- `special = true` allows special characters.
- `override_special` controls which special characters can be used.

We also generate a random suffix to avoid naming conflicts:

```hcl
resource "random_id" "suffix" {
  byte_length = 4
}
```

### 2. Storing Credentials in Secrets Manager

File: `modules/secrets/main.tf`

The generated credentials are stored in AWS Secrets Manager.

```hcl
resource "aws_secretsmanager_secret" "db_password" {
  name = "${var.project_name}-${var.environment}-db-password-${random_id.suffix.hex}"

  description = "Database password for ${var.project_name}"
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id = aws_secretsmanager_secret.db_password.id

  secret_string = jsonencode({
    username = var.db_username
    password = random_password.db_password.result
    engine   = "mysql"
  })
}
```

**Why use Secrets Manager?**

Instead of hardcoding credentials inside application code or user-data, we store them in a managed AWS secret.

The module exposes two important outputs:

- `db_secret_arn`: The ARN EC2 uses to retrieve the secret.
- `db_password`: The generated password passed to RDS.

The password output should be marked `sensitive = true`.

### 3. Connecting the Modules

File: `main.tf`

The root module coordinates the child modules and passes information between them.

The important connections are:

```hcl
module "secrets" {
  source = "./modules/secrets"

  project_name = var.project_name
  environment  = var.environment
  db_username  = var.db_username
}

module "rds" {
  source = "./modules/rds"

  # Other RDS configuration omitted

  db_password = module.secrets.db_password
}

module "ec2" {
  source = "./modules/ec2"

  # Other EC2 configuration omitted

  db_host       = module.rds.db_endpoint
  db_secret_arn = module.secrets.db_secret_arn
  aws_region    = var.aws_region
}
```

**Important distinction:**

- RDS receives the actual database password from the Secrets module.
- EC2 receives only the secret ARN.
- The application retrieves the password directly from Secrets Manager at runtime.

This avoids injecting the database password into the EC2 user-data template.

### 4. IAM Role for EC2

File: `modules/ec2/iam.tf`

EC2 needs permission to retrieve the secret.

We create an IAM role trusted by the EC2 service, an IAM policy, and an instance profile.

The policy grants only:

```hcl
Action = [
  "secretsmanager:GetSecretValue"
]

Resource = var.db_secret_arn
```

The instance profile is attached to the EC2 instance:

```hcl
iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
```

**Why is this important?**

The application does not need AWS access keys stored in a file or environment variable.

Instead, boto3 automatically obtains temporary credentials through the EC2 instance role.

### 5. Retrieving the Secret in the Flask Application

File: `modules/ec2/templates/user_data.sh`

The user-data script installs Python dependencies, creates the application directory and virtual environment, writes the Flask application, and configures its systemd service.

The Flask application retrieves the secret using boto3:

```python
import boto3
import json

DB_SECRET_ARN = "${db_secret_arn}"

def get_db_config():
    client = boto3.client(
        "secretsmanager",
        region_name="${aws_region}"
    )

    response = client.get_secret_value(
        SecretId=DB_SECRET_ARN
    )

    secret = json.loads(response["SecretString"])

    return {
        "host": "${db_host}",
        "user": secret["username"],
        "password": secret["password"],
        "database": "${db_name}"
    }

DB_CONFIG = get_db_config()
```

**How this works:**

1. The application creates a Secrets Manager client.
2. boto3 uses the EC2 instance role automatically.
3. The application requests the secret using its ARN.
4. Secrets Manager returns the secret JSON.
5. The application extracts the username and password.
6. The application uses the RDS endpoint supplied by Terraform to connect to MySQL.

The application retrieves the secret at startup in this implementation. If the database password is rotated, the application will need to refresh its credentials or restart.

### 6. Network Isolation and Security Groups

File: `modules/security_groups/main.tf`

The web server and database use separate security groups.

**Web Server Security Group**

Allows HTTP traffic on port 80 for browser access.

SSH access, if enabled, should be restricted to a trusted IP address.

**Database Security Group**

```hcl
ingress {
  description     = "MySQL from web server"
  from_port       = 3306
  to_port         = 3306
  protocol        = "tcp"
  security_groups = [aws_security_group.web.id]
}
```

Only the web server security group can access MySQL on port 3306.

This is an important example of least-privilege network access.

### 7. VPC and Private Subnets

File: `modules/vpc/main.tf`

The VPC contains:

- One public subnet for EC2.
- Two private subnets for the RDS DB subnet group.
- An Internet Gateway for public subnet connectivity.
- A route table for public internet access.

The private subnets span two Availability Zones to meet the RDS DB subnet group requirement.

The RDS instance is not publicly accessible.

---

## 🛠️ Prerequisites

Before deployment, ensure you have:

1. Terraform installed.
2. AWS CLI installed and configured.
3. AWS credentials with the required permissions.
4. An AWS region configured as `us-east-1` for this demo.

Required AWS permissions include access to:

- EC2 instances, instance profiles, and security groups.
- VPCs, subnets, route tables, and Internet Gateways.
- RDS instances and DB subnet groups.
- Secrets Manager secrets and secret versions.
- IAM roles, policies, and instance profiles.

---

## 🚀 Deployment Guide

### Step 1: Initialize Terraform

```bash
terraform init
```

Initializes the Terraform working directory and downloads the required providers.

### Step 2: Format and Validate

```bash
terraform fmt -recursive
terraform validate
```

### Step 3: Review the Plan

```bash
terraform plan
```

Terraform calculates the dependency graph and displays the resources it intends to create.

For example:

- VPC before subnets.
- Subnets before the RDS subnet group.
- Security groups before EC2 and RDS.
- Secrets before the RDS password configuration.
- IAM permissions and instance profile before EC2 application deployment.

### Step 4: Apply the Configuration

```bash
terraform apply
```

Review the proposed changes and approve them.

> ⏳ **Wait time:** RDS provisioning can take several minutes. EC2 also needs time to complete its user-data bootstrap script.

### Step 5: Retrieve the Application URL

```bash
terraform output application_url
```

Open the output URL in your browser.

---

## 🧪 Verification and Testing

### 1. Verify the Web Application

Once the application is running, open the application URL.

You should see the application dashboard with:

**🚀 Terraform RDS Demo**

**Status: ● Connected to RDS**

This confirms the application has successfully connected to the MySQL database.

### 2. Test Message Storage

1. Enter a message, such as `HELLO WORLD`.
2. Click **Save Message**.
3. Wait for the page to reload.
4. Check the Recent Messages section.
5. Confirm that your message appears with its timestamp.
6. Refresh the browser and verify that the message remains.

This confirms the application can write to and retrieve data from RDS.

### 3. Verify EC2

Open the AWS Console:

1. Navigate to EC2 → Instances.
2. Select the Day 22 web server.
3. Verify that the instance is running.
4. Check its security group.
5. Confirm that HTTP traffic on port 80 is allowed.

### 4. Verify RDS

Open RDS → Databases.

Verify:

- The database status is `Available`.
- The engine is MySQL.
- The database is associated with the expected VPC.
- The database is not publicly accessible.
- The DB subnet group uses the private subnets.
- The database security group allows port 3306 only from the web server security group.

### 5. Verify Secrets Manager

Open AWS Secrets Manager.

1. Find the secret created by the Terraform Secrets module.
2. Open the secret.
3. Select **Retrieve secret value**.
4. Verify that it contains the generated username and password.

Do not expose the retrieved password in screenshots, public repositories, or shared logs.

### 6. Verify the EC2 IAM Role

Open EC2 → Instances → select the instance.

Check the IAM role attached to the instance.

Verify that the role has permission to call:

```text
secretsmanager:GetSecretValue
```

on the intended secret ARN.

---

## 🔍 Troubleshooting

| Issue | Possible Cause | Solution |
|---|---|---|
| Browser cannot reach application | Flask service not running or HTTP blocked | Check service status and port 80 security group |
| Application shows Disconnected | RDS not ready or database connection issue | Check RDS status, endpoint, and security groups |
| AccessDeniedException | IAM role lacks permission | Check instance profile and Secrets Manager policy |
| Secret retrieval fails | Incorrect secret ARN or AWS region | Verify the ARN and region |
| Flask service not found | User-data did not finish executing | Inspect cloud-init logs |
| User-data reports Exec format error | Missing shebang or blank line before `#!/bin/bash` | Ensure the shebang is the first line |
| App directory does not exist | Bootstrap script did not execute successfully | Inspect cloud-init logs and bootstrap output |

### Useful Debugging Commands

Check cloud-init:

```bash
sudo cloud-init status --long
```

Inspect user-data output:

```bash
sudo tail -n 50 /var/log/cloud-init-output.log
```

Check the Flask service:

```bash
sudo systemctl status flask-app --no-pager -l
```

Read application service logs:

```bash
sudo journalctl -u flask-app -n 50 --no-pager
```

Check whether port 80 is listening:

```bash
sudo ss -lntp | grep ':80'
```

Test the application locally:

```bash
curl -v http://localhost/
```

If user-data failed on an existing instance, remember that cloud-init normally runs user-data once per instance. Correcting the file does not automatically rerun it. For this demo, after checking the script is safe to rerun, you can execute it manually:

```bash
sudo bash -c 'set -o pipefail; bash -x /var/lib/cloud/instance/user-data.txt 2>&1 | tee /tmp/user-data-rerun.log'
```

Then inspect the log if it fails:

```bash
sudo tail -n 40 /tmp/user-data-rerun.log
```

---

## 🧠 Important Learning Points

### 1. Terraform Module Communication

A root module passes values between child modules using outputs and input variables.

For example:

- VPC module exposes `vpc_id`.
- Security Groups module receives `vpc_id`.
- RDS module receives private subnet IDs and its security group ID.
- EC2 module receives its subnet, security group, RDS endpoint, and secret ARN.

### 2. Terraform Dependency Graph

Terraform automatically creates dependencies when one resource references another resource's output.

Explicit `depends_on` can be used when a dependency is not otherwise represented by a direct reference.

### 3. Secrets Manager vs. Terraform State

Secrets Manager provides a managed place to store and retrieve credentials.

However, the generated password is also passed through Terraform to configure RDS and can exist in Terraform state.

Marking an output as sensitive hides it from ordinary CLI output; it does not encrypt or remove the value from state.

Protect the Terraform state backend with encryption and strict access permissions.

### 4. IAM Roles vs. Access Keys

EC2 uses an IAM instance profile to obtain temporary AWS credentials.

This is safer than manually placing long-lived AWS access keys on the EC2 instance.

### 5. Security Groups as Network Boundaries

The web server can communicate with the database on port 3306, but the database does not accept direct public internet connections.

This is an example of restricting access based on the source security group.

---

## 🧹 Cleanup

RDS and EC2 resources can generate AWS charges, even when the application is not actively being used.

When the demo is complete, run:

```bash
terraform destroy
```

Review the resources and approve destruction.

If you use a pre-existing S3 backend bucket for Terraform state, it is separate from this project's managed resources. Do not delete it as part of the demo cleanup.

---

## 🎯 Final Project Result

**Successfully deployed a Flask web application on EC2 with an RDS MySQL backend using modular Terraform.**

Verified functionality:

- EC2 application is accessible through the browser.
- Application successfully retrieves credentials from Secrets Manager.
- IAM instance role provides the required secret access.
- Application connects to RDS.
- Messages can be saved and retrieved from MySQL.
- Database remains isolated in private subnets.

**Day 22 completed: RDS Database & Modular Terraform (Mini Project 8).**