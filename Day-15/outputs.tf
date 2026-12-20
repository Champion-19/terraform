output "peering_connection_id" {
  description = "VPC peering connection ID"
  value       = aws_vpc_peering_connection.cross_region.id
}

output "primary_instance" {
  description = "Primary EC2 public and private IPs"
  value = {
    id         = aws_instance.primary.id
    public_ip  = aws_instance.primary.public_ip
    private_ip = aws_instance.primary.private_ip
  }
}

output "secondary_instance" {
  description = "Secondary EC2 public and private IPs"
  value = {
    id         = aws_instance.secondary.id
    public_ip  = aws_instance.secondary.public_ip
    private_ip = aws_instance.secondary.private_ip
  }
}
