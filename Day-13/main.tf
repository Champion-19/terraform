
# Data source to get the existing VPC
data "aws_vpc" "shared" {
  default = true
}

# Data source to get the existing subnet
data "aws_subnet" "shared" {
  vpc_id            = data.aws_vpc.shared.id
  availability_zone = "us-east-1a"
}

# Data source for the latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "main" {
  ami           = data.aws_ami.amazon_linux_2.id
  instance_type = "t3.micro"
  subnet_id     = data.aws_subnet.shared.id
  private_ip    = "172.31.10.50"

  tags = {
    Name = "day13-instance"
  }

}