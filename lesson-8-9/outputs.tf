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
