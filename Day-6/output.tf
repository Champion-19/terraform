# Output Variables - Values returned after Terraform apply
output "bucket_name" {
  description = "Full bucket name with environment prefix"
  value       = local.full_bucket_name
}

output "bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.test_backend.arn
}

output "environment" {
  description = "Environment from input variable"
  value       = var.environment
}

output "tags" {
  description = "Tags from local variable"
  value       = local.common_tags
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.my_vpc.id
}

output "subnet_id" {
  description = "ID of the Subnet"
  value       = aws_subnet.my_subnet.id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.my_igw.id
}

output "route_table_id" {
  description = "ID of the Route Table"
  value       = aws_route_table.my_route_table.id
}

output "security_group_id" {
  description = "ID of the Security Group"
  value       = aws_security_group.demo_sg.id
}

output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.demo_instance.id
}

output "instance_public_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.demo_instance.public_ip
}
