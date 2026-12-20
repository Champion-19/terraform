# ------------------------------------------------------------------------------
# IAM Role & Instance Profiles (SSM Session Manager - no key pair required)
# ------------------------------------------------------------------------------
resource "aws_iam_role" "ssm_ec2" {
  name = "${local.name_prefix}-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "primary_ssm" {
  name = "${local.name_prefix}-primary-ssm-profile"
  role = aws_iam_role.ssm_ec2.name
  tags = local.common_tags
}

resource "aws_iam_instance_profile" "secondary_ssm" {
  provider = aws.west
  name     = "${local.name_prefix}-secondary-ssm-profile"
  role     = aws_iam_role.ssm_ec2.name
  tags     = local.common_tags
}

# ------------------------------------------------------------------------------
# Primary VPC (us-east-1)
# ------------------------------------------------------------------------------
resource "aws_vpc" "primary" {
  cidr_block           = local.primary_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name   = "${local.name_prefix}-primary-vpc"
    Region = var.primary_region
  })
}

resource "aws_subnet" "primary_public" {
  vpc_id                  = aws_vpc.primary.id
  cidr_block              = local.primary_subnet_cidr
  availability_zone       = local.primary_az
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-primary-public-subnet"
  })
}

resource "aws_internet_gateway" "primary" {
  vpc_id = aws_vpc.primary.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-primary-igw"
  })
}

resource "aws_route_table" "primary_public" {
  vpc_id = aws_vpc.primary.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.primary.id
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-primary-rt"
  })
}

resource "aws_route_table_association" "primary_public" {
  subnet_id      = aws_subnet.primary_public.id
  route_table_id = aws_route_table.primary_public.id
}

resource "aws_security_group" "primary" {
  name        = "${local.name_prefix}-primary-sg"
  description = "Allow ICMP and HTTP/TCP from secondary VPC over peering"
  vpc_id      = aws_vpc.primary.id

  ingress {
    description = "ICMP (ping) from secondary VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [local.secondary_vpc_cidr]
  }

  ingress {
    description = "HTTP (curl) from secondary VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [local.secondary_vpc_cidr]
  }

  ingress {
    description = "All TCP from secondary VPC"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [local.secondary_vpc_cidr]
  }

  egress {
    description = "Allow outbound traffic for SSM, updates, and peering replies"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-primary-sg"
  })
}

resource "aws_instance" "primary" {
  ami                         = data.aws_ami.primary_al2.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.primary_public.id
  vpc_security_group_ids      = [aws_security_group.primary.id]
  iam_instance_profile        = aws_iam_instance_profile.primary_ssm.name
  associate_public_ip_address = true
  user_data                   = local.primary_user_data

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-primary-ec2"
  })
}

# ------------------------------------------------------------------------------
# Secondary VPC (us-west-1)
# ------------------------------------------------------------------------------
resource "aws_vpc" "secondary" {
  provider             = aws.west
  cidr_block           = local.secondary_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name   = "${local.name_prefix}-secondary-vpc"
    Region = var.secondary_region
  })
}

resource "aws_subnet" "secondary_public" {
  provider                = aws.west
  vpc_id                  = aws_vpc.secondary.id
  cidr_block              = local.secondary_subnet_cidr
  availability_zone       = local.secondary_az
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-secondary-public-subnet"
  })
}

resource "aws_internet_gateway" "secondary" {
  provider = aws.west
  vpc_id   = aws_vpc.secondary.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-secondary-igw"
  })
}

resource "aws_route_table" "secondary_public" {
  provider = aws.west
  vpc_id   = aws_vpc.secondary.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.secondary.id
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-secondary-rt"
  })
}

resource "aws_route_table_association" "secondary_public" {
  provider       = aws.west
  subnet_id      = aws_subnet.secondary_public.id
  route_table_id = aws_route_table.secondary_public.id
}

resource "aws_security_group" "secondary" {
  provider    = aws.west
  name        = "${local.name_prefix}-secondary-sg"
  description = "Allow ICMP and HTTP/TCP from primary VPC over peering"
  vpc_id      = aws_vpc.secondary.id

  ingress {
    description = "ICMP (ping) from primary VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [local.primary_vpc_cidr]
  }

  ingress {
    description = "HTTP (curl) from primary VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [local.primary_vpc_cidr]
  }

  ingress {
    description = "All TCP from primary VPC"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [local.primary_vpc_cidr]
  }

  egress {
    description = "Allow outbound traffic for SSM, updates, and peering replies"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-secondary-sg"
  })
}

resource "aws_instance" "secondary" {
  provider                    = aws.west
  ami                         = data.aws_ami.secondary_al2.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.secondary_public.id
  vpc_security_group_ids      = [aws_security_group.secondary.id]
  iam_instance_profile        = aws_iam_instance_profile.secondary_ssm.name
  associate_public_ip_address = true
  user_data                   = local.secondary_user_data

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-secondary-ec2"
  })
}

# ------------------------------------------------------------------------------
# Cross-Region VPC Peering & Bidirectional Routes
# ------------------------------------------------------------------------------
resource "aws_vpc_peering_connection" "cross_region" {
  vpc_id        = aws_vpc.primary.id
  peer_vpc_id   = aws_vpc.secondary.id
  peer_owner_id = data.aws_caller_identity.current.account_id
  peer_region   = var.secondary_region
  auto_accept   = false

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-peer-requester"
  })
}

resource "aws_vpc_peering_connection_accepter" "cross_region" {
  provider                  = aws.west
  vpc_peering_connection_id = aws_vpc_peering_connection.cross_region.id
  auto_accept               = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-peer-accepter"
  })
}

resource "aws_route" "primary_to_secondary" {
  route_table_id            = aws_route_table.primary_public.id
  destination_cidr_block    = local.secondary_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.cross_region.id

  depends_on = [aws_vpc_peering_connection_accepter.cross_region]
}

resource "aws_route" "secondary_to_primary" {
  provider                  = aws.west
  route_table_id            = aws_route_table.secondary_public.id
  destination_cidr_block    = local.primary_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.cross_region.id

  depends_on = [aws_vpc_peering_connection_accepter.cross_region]
}
