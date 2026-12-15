
# ------------------------------------------
# TERRAFORM AND PROVIDER CONFIGURATION
# ------------------------------------------

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }

  # Remote backend configuration
  backend "s3" {
    bucket       = "terraform-state-bucket-demo19-469117052106-us-east-1-an"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}

# ------------------------------------------
# AWS PROVIDER
# ------------------------------------------

provider "aws" {
  region = "us-east-1"
}

# ------------------------------------------
# AMAZON LINUX AMI LOOKUP
# ------------------------------------------

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "image-id"
    values = ["ami-0f293769d5acd59b0"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ------------------------------------------
# VPC
# ------------------------------------------

resource "aws_vpc" "my_vpc" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name        = "demo-vpc"
    Environment = var.environment
  }
}

# ------------------------------------------
# SUBNET
# ------------------------------------------

resource "aws_subnet" "my_subnet" {
  vpc_id                  = aws_vpc.my_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name        = "demo-subnet"
    Environment = var.environment
  }
}

# ------------------------------------------
# INTERNET GATEWAY
# ------------------------------------------

resource "aws_internet_gateway" "my_igw" {
  vpc_id = aws_vpc.my_vpc.id

  tags = {
    Name        = "demo-igw"
    Environment = var.environment
  }
}

# ------------------------------------------
# ROUTE TABLE
# ------------------------------------------

resource "aws_route_table" "my_route_table" {
  vpc_id = aws_vpc.my_vpc.id

  tags = {
    Name        = "demo-route-table"
    Environment = var.environment
  }
}

# ------------------------------------------
# INTERNET ROUTE
# ------------------------------------------

resource "aws_route" "my_route" {
  route_table_id         = aws_route_table.my_route_table.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.my_igw.id
}

# ------------------------------------------
# ROUTE TABLE ASSOCIATION
# ------------------------------------------

resource "aws_route_table_association" "my_route_table_association" {
  subnet_id      = aws_subnet.my_subnet.id
  route_table_id = aws_route_table.my_route_table.id
}

# ------------------------------------------
# SECURITY GROUP
# ------------------------------------------

resource "aws_security_group" "demo_sg" {
  name        = "demo-security-group"
  description = "Security group for demo instance"
  vpc_id      = aws_vpc.my_vpc.id

  # Allow SSH from anywhere
  ingress {
    description = "SSH access from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "demo-security-group"
    Environment = var.environment
  }
}

# ------------------------------------------
# EC2 INSTANCE
# ------------------------------------------

resource "aws_instance" "demo_instance" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.my_subnet.id
  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.demo_sg.id
  ]

  tags = {
    Name        = "demo-instance"
    Environment = var.environment
  }
}

# ------------------------------------------
# RANDOM STRING
# ------------------------------------------

resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

# ------------------------------------------
# TEST S3 BUCKET
# ------------------------------------------

resource "aws_s3_bucket" "test_backend" {
  bucket = "test-remote-backend-${random_string.bucket_suffix.result}"

  tags = {
    Name        = "Test Backend Bucket"
    Environment = var.environment
  }
}
