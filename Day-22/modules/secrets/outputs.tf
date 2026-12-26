
output "db_secret_arn" {
  description = "ARN of the database credentials secret"
  value       = aws_secretsmanager_secret.db_password.arn
}

output "db_password" {
  description = "Generated database password for RDS"
  value       = random_password.db_password.result
  sensitive   = true
}