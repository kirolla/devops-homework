output "vpc_id" {
  value = module.vpc.vpc_id
}

output "private_subnets" {
  value = module.vpc.private_subnets
}

output "ecr_repository_url" {
  description = "ECR repository URL for Django app"
  value       = var.ecr_repository_url
}

output "db_endpoint" {
  description = "Database endpoint (Aurora cluster or RDS instance)"
  value       = module.rds.endpoint
  sensitive   = true
}

output "db_port" {
  description = "Database port"
  value       = module.rds.port
}

output "db_name" {
  description = "Database name"
  value       = module.rds.database_name
}

output "db_security_group_id" {
  description = "Security group ID for database access"
  value       = module.rds.security_group_id
}

output "use_aurora" {
  description = "Whether Aurora was used"
  value       = module.rds.use_aurora
}
