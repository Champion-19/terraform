output "instance_id" {
  description = "instance id of the ec2 instance"
  value       = aws_instance.web.id
}

output "public_ip" {
  description = "Public ip of the instance"
  value       = aws_instance.web.public_ip
}

output "public_dns" {
  description = "public dns of the instance"
  value       = aws_instance.web.public_dns
}
