
# IAM role assumed by the EC2 service
resource "aws_iam_role" "ec2_secrets_role" {
  name = "${var.project_name}-${var.environment}-ec2-secrets-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

# Allow EC2 to retrieve the specific database secret
resource "aws_iam_role_policy" "secrets_access" {
  name = "${var.project_name}-${var.environment}-secrets-access"

  role = aws_iam_role.ec2_secrets_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "secretsmanager:GetSecretValue"
      ]

      Resource = var.db_secret_arn
    }]
  })
}

# Instance profile attaches the role to EC2
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.project_name}-${var.environment}-ec2-profile"

  role = aws_iam_role.ec2_secrets_role.name
}
