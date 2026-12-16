
output "instance_ids" {
  description = "IDs of the created EC2 instances"

  value = {
    for name, instance in aws_instance.web_server :
    name => instance.id
  }
}

output "instance_types" {
  description = "EC2 instance types"

  value = {
    for name, instance in aws_instance.web_server :
    name => instance.instance_type
  }
}

output "instance_public_ips" {
  description = "Public IP addresses (none assigned in this configuration)"

  value = {
    for name, instance in aws_instance.web_server :
    name => instance.public_ip
  }
}

output "ami_id" {
  description = "Amazon Linux 2023 AMI used"
  value       = data.aws_ami.amazon_linux.id
}
