# ==============================
# Data Sources
# ==============================

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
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

data "aws_region" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "random_id" "day09_suffix" {
  byte_length = 4
}

# ==============================
# 1. prevent_destroy & ignore_changes (S3 Bucket)
# ==============================

resource "aws_s3_bucket" "protected_bucket" {
  bucket = "day09-protected-${var.environment}-${random_id.day09_suffix.hex}"

  tags = merge(
    var.resource_tags,
    {
      Name        = "day09-protected-bucket"
      Environment = var.environment
      owner       = "terraform"
    }
  )

  lifecycle {
    # Set to true only when testing destroy protection; keep false for easy cleanup
    prevent_destroy = false
    ignore_changes = [
      tags["owner"]
    ]
  }
}

# ==============================
# 2. replace_triggered_by (Security Group -> EC2 Instance)
# ==============================

resource "aws_security_group" "app_sg" {
  name        = "day09-app-sg-${var.environment}-${random_id.day09_suffix.hex}"
  description = "Security group with trigger tag for Day-09 replace_triggered_by"

  tags = merge(
    var.resource_tags,
    {
      Name    = "day09-app-sg"
      Version = random_id.day09_suffix.hex
    }
  )
}

resource "aws_instance" "app_server" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.ec2_instance_type
  vpc_security_group_ids = [aws_security_group.app_sg.id]

  tags = merge(
    var.resource_tags,
    {
      Name = "day09-app-server"
      Demo = "replace_triggered_by"
    }
  )

  lifecycle {
    replace_triggered_by = [
      aws_security_group.app_sg.tags["Version"]
    ]
  }
}

# ==============================
# 3. precondition & postcondition (Regional & Tag Validation)
# ==============================

resource "aws_s3_bucket" "regional_validation" {
  bucket = "day09-regional-val-${var.environment}-${random_id.day09_suffix.hex}"

  tags = merge(
    var.resource_tags,
    {
      Name = "day09-regional-validation"
      Demo = "precondition_postcondition"
    }
  )

  lifecycle {
    precondition {
      condition     = contains(var.allowed_regions, data.aws_region.current.region)
      error_message = "ERROR: Resource creation not allowed in ${data.aws_region.current.region}. Allowed regions: ${join(", ", var.allowed_regions)}."
    }

    postcondition {
      condition     = contains(keys(self.tags), "Demo")
      error_message = "ERROR: Missing required 'Demo' tag after resource creation."
    }
  }
}

# ==============================
# 4. create_before_destroy with for_each (S3 Buckets)
# ==============================

resource "aws_s3_bucket" "app_buckets" {
  for_each = var.bucket_names

  bucket = "${each.value}-${var.environment}-${random_id.day09_suffix.hex}"

  tags = merge(
    var.resource_tags,
    {
      Name   = each.value
      Bucket = each.key
      Demo   = "create_before_destroy"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================
# 5. Combined Lifecycle Rules (DynamoDB Table)
# ==============================

resource "aws_dynamodb_table" "combined_lifecycle_demo" {
  name         = "day09-${var.environment}-audit-table-${random_id.day09_suffix.hex}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = merge(
    var.resource_tags,
    {
      Name        = "day09-audit-table"
      Environment = var.environment
      Demo        = "combined_lifecycle"
    }
  )

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["Demo"]
    ]

    precondition {
      condition     = contains(keys(var.resource_tags), "Project")
      error_message = "ERROR: var.resource_tags must include a 'Project' tag."
    }

    postcondition {
      condition     = self.billing_mode == "PAY_PER_REQUEST" || self.billing_mode == "PROVISIONED"
      error_message = "ERROR: Unexpected billing_mode '${self.billing_mode}'."
    }
  }
}
