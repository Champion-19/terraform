module "network" {
  source             = "./modules/network"
  name               = var.name
  vpc_id             = data.aws_vpc.default.id
  private_subnet_ids = data.aws_subnets.default.ids
  db_port            = var.db_port
}

module "ec2" {
  source             = "./modules/ec2"
  name               = var.name
  subnet_id          = data.aws_subnets.default.ids[0]
  security_group_ids = [module.network.ec2_sg_id]
  instance_type      = var.instance_type
  ami_id             = data.aws_ami.ubuntu.id
}

module "rds" {
  source                = "./modules/rds"
  name                  = var.name
  private_subnet_ids    = data.aws_subnets.default.ids
  rds_security_group_id = module.network.rds_sg_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_port               = var.db_port
  depends_on            = [module.network]
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
