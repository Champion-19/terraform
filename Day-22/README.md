# Day 22: RDS Database (Mini Project 8)

## Overview

This project demonstrates deploying a web application connected to an AWS RDS MySQL database using Terraform and a modular infrastructure architecture.

The application runs on an Ubuntu EC2 instance using Flask. It connects to a private RDS MySQL database, while AWS Secrets Manager securely stores the database credentials.

The project focuses on Terraform modules, AWS networking, database connectivity, IAM permissions, and secure secret management.

### Infrastructure Components

- **VPC:** Custom AWS network with public and private subnets.
- **EC2:** Ubuntu 22.04 instance running a Flask web application.
- **RDS:** Managed MySQL 8.0 database deployed in private subnets.
- **Security Groups:** Control communication between the web server and database.
- **AWS Secrets Manager:** Stores the automatically generated database credentials.
- **IAM Role and Instance Profile:** Allow EC2 to retrieve the database credentials securely.
- **Random Provider:** Generates a strong database password and a unique suffix for the secret name.

---

## Architecture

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
       | Ubuntu 22.04 |           | Private Access |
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

### Application Connection Flow

1. A user accesses the Flask application through the EC2 public IP.
2. The Flask application runs on EC2.
3. EC2 uses its attached IAM role to retrieve database credentials from AWS Secrets Manager.
4. The application uses the retrieved username and password, along with the RDS endpoint, to connect to MySQL.
5. Users can save messages, which are stored in the RDS database.
6. The application retrieves and displays the saved messages.

---

## Project Structure

```text
day22/
│
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars.example
├── README.md
├── demo_guide.md
│
└── modules/
    │
    ├── vpc/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── security_groups/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── rds/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── ec2/
    │   ├── main.tf
    │   ├── variables.tf
    │   ├── outputs.tf
    │   ├── iam.tf
    │   └── templates/
    │       └── user_data.sh
    │
    └── secrets/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

---

## Prerequisites

Before deploying this project, ensure you have:

- Terraform installed (version 1.0 or later).
- AWS CLI installed and configured.
- An AWS account with permissions to create the required resources.
- AWS credentials configured locally.
- The required Terraform providers declared in the configuration.

The project uses:

- AWS provider: `hashicorp/aws`
- Random provider: `hashicorp/random`

The deployment examples use the `us-east-1` AWS region.

---

## Deployment Guide

### 1. Configure Variables

Create a `terraform.tfvars` file using `terraform.tfvars.example` as a reference.

Example:

```hcl
project_name = "day22-rds-demo"
environment  = "dev"
aws_region   = "us-east-1"

db_name     = "webappdb"
db_username = "admin"

db_instance_class   = "db.t3.micro"
db_allocated_storage = 20
db_engine_version   = "8.0"
ec2_instance_type   = "t3.micro"
```

The exact variable names and values should match the root `variables.tf` file.

**Note:** The database password is generated automatically using Terraform's Random provider. You do not need to hardcode it in `terraform.tfvars`.

### 2. Initialize Terraform

```bash
terraform init
```

Initializes the working directory, configures the backend if specified, and downloads the required providers.

### 3. Format and Validate

```bash
terraform fmt -recursive
terraform validate
```

### 4. Review the Execution Plan

```bash
terraform plan
```

Review the resources Terraform intends to create, modify, or destroy.

### 5. Deploy Infrastructure

```bash
terraform apply
```

Review and approve the execution plan.

RDS provisioning may take several minutes.

### 6. Access the Application

Retrieve the application URL:

```bash
terraform output application_url
```

Open the URL in your browser.

The application should display:

**Connected to RDS**

You can submit a message using the application form. The message should appear under Recent Messages after it is saved.

---

## Application Endpoints

| Endpoint | Description |
|---|---|
| `/` | Main Flask application dashboard |
| `/health` | Checks application/database connectivity |
| `/db-info` | Displays database information |

---

## Terraform Modules

### 1. VPC Module

Responsible for creating the network infrastructure:

- Custom VPC.
- Public subnet.
- Two private subnets.
- Internet Gateway.
- Public route table and subnet association.

The public subnet hosts the EC2 instance, while the private subnets are used by RDS.

### 2. Security Groups Module

Creates security groups for the web server and database.

**Web Server Security Group**

- HTTP traffic on port 80.
- SSH on port 22, if enabled.
- Outbound traffic required by the application.

**Database Security Group**

- MySQL traffic on port 3306.
- Inbound access only from the web server security group.

The database is not exposed directly to the public internet.

### 3. Secrets Module

Responsible for generating and storing database credentials.

It uses:

- `random_password` to generate a strong database password.
- `random_id` to generate a unique suffix for the secret name.
- `aws_secretsmanager_secret` to create the secret.
- `aws_secretsmanager_secret_version` to store the credentials.

The secret contains the database username and generated password.

The module exposes:
- `db_secret_arn`
- `db_password` (marked sensitive)

The password output is passed to the RDS module to configure the database master password.

### 4. RDS Module

Creates the managed MySQL database.

Responsibilities include:

- Creating the RDS DB subnet group.
- Deploying the MySQL database in private subnets.
- Associating the database security group.
- Configuring the database name, username, password, storage, and instance class.

The RDS endpoint is exposed as a module output for the EC2 application.

### 5. EC2 Module

Creates the Ubuntu EC2 instance and configures the Flask application.

Responsibilities include:

- Looking up the Ubuntu 22.04 AMI.
- Creating the EC2 instance.
- Attaching the web server security group.
- Associating an IAM instance profile.
- Passing application configuration through `templatefile`.
- Installing Python dependencies and configuring the Flask systemd service.

The EC2 instance receives the **Secrets Manager ARN**, not the database password.

### 6. IAM Configuration

The EC2 module creates:

- An IAM role trusted by the EC2 service.
- An IAM policy granting `secretsmanager:GetSecretValue` access to the specific database secret.
- An IAM instance profile attached to EC2.

This allows the Flask application to retrieve credentials without storing AWS access keys on the instance.

---

## Security Considerations

1. **No hardcoded database password:** The password is generated using Terraform's Random provider and stored in Secrets Manager.
2. **Runtime secret retrieval:** EC2 retrieves the database credentials through its IAM role.
3. **Least privilege IAM:** The EC2 role is granted access to the specific secret rather than all secrets.
4. **Private database:** RDS is deployed in private subnets.
5. **Restricted database access:** MySQL port 3306 accepts traffic from the web server security group only.
6. **SSH restrictions:** If SSH is enabled, restrict access to your trusted public IP using a `/32` CIDR instead of `0.0.0.0/0`.
7. **Terraform state security:** Terraform state can contain sensitive values, including the generated database password. Protect remote state with appropriate access controls and encryption.

**Important:** Marking a Terraform output or variable as `sensitive` hides it from normal CLI display; it does not remove the value from Terraform state.

This is a learning/demo deployment. Additional controls such as HTTPS, an Application Load Balancer, private application access, backups, monitoring, and secret rotation should be considered before production use.

---

## Troubleshooting

| Issue | Possible Cause | Solution |
|---|---|---|
| Application URL not responding | Flask service not running or port 80 blocked | Check the systemd service, EC2 security group, and user-data logs |
| Database disconnected | RDS not ready or security group issue | Verify RDS status and database security group rules |
| Secrets Manager AccessDeniedException | IAM role or policy issue | Verify the EC2 instance profile and secret ARN permissions |
| User-data execution failed | Bootstrap script error | Inspect `/var/log/cloud-init-output.log` and `/var/log/cloud-init.log` |
| Flask service not found | User-data did not finish configuring the service | Inspect cloud-init execution and rerun the script carefully if appropriate |
| RDS creation takes time | Database provisioning | Wait for RDS status to become `available` |

### Useful EC2 Debugging Commands

Check cloud-init status:

```bash
sudo cloud-init status --long
```

Inspect user-data execution logs:

```bash
sudo tail -n 50 /var/log/cloud-init-output.log
```

Check the Flask service:

```bash
sudo systemctl status flask-app --no-pager -l
```

Inspect Flask service logs:

```bash
sudo journalctl -u flask-app -n 50 --no-pager
```

Check whether the application is listening on port 80:

```bash
sudo ss -lntp | grep ':80'
```

Test the application locally:

```bash
curl -v http://localhost/
```

---

## Terraform Outputs

| Output | Description |
|---|---|
| `vpc_id` | ID of the created VPC |
| `web_server_public_ip` | Public IP of the EC2 instance |
| `web_server_public_dns` | Public DNS of the EC2 instance |
| `application_url` | URL to access the Flask application |
| `rds_endpoint` | RDS database endpoint |
| `rds_port` | RDS database port |
| `database_name` | Name of the MySQL database |

---

## Cleanup

When finished testing, destroy the resources to avoid unnecessary AWS charges.

```bash
terraform destroy
```

Review and approve the destruction.

**Important:** If Terraform uses a pre-existing S3 bucket for remote state, that bucket is separate from the resources managed by this project and should not be deleted as part of this cleanup.

---

## Learning Outcomes

By completing Day 22, you have practiced:

- Building reusable Terraform modules.
- Connecting modules through input and output variables.
- Creating a VPC with public and private subnets.
- Deploying EC2 and RDS resources.
- Configuring security groups for application-to-database communication.
- Generating passwords using the Random provider.
- Managing credentials with AWS Secrets Manager.
- Creating IAM roles and instance profiles.
- Retrieving secrets from an EC2 instance using boto3.
- Bootstrapping an application with EC2 user-data.
- Debugging cloud-init and systemd services.
- Verifying a real application-to-database connection.

**Day 22 completed: Terraform Modular RDS Application Deployment.**