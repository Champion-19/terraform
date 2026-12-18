output "instance_public_ip" {
  description = "Public IP addresses of the EC2 instances"
  value       = aws_instance.conditional_example[*].public_ip
}

output "instance_type_list" {
  value = local.all_instance_type
}

output "instance_public_ip_list" {
  value = local.all_instance_public_ip
}
