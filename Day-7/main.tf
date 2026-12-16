# Find the latest Amazon Linux 2023 AMI in us-east-1
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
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

# Create two EC2 instances using the list of objects
resource "aws_instance" "web_server" {
  for_each = {
    for instance in var.instances :
    instance.name => instance
  }

  ami           = data.aws_ami.amazon_linux.id
  instance_type = each.value.instance_type

  monitoring = each.value.monitoring

  # EBS root volume configuration
  root_block_device {
    volume_size = each.value.storage_size
    volume_type = "gp3"
    encrypted   = true
  }

  # Do not assign public IP addresses
  associate_public_ip_address = false

  tags = merge(
    var.common_tags,
    {
      Name = each.value.name
    }
  )
}
