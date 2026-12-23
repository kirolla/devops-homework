output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value = module.eks.cluster_certificate_authority_data
}

output "oidc_provider_arn" {
  value = module.eks.oidc_provider_arn
}

output "oidc_issuer_url" {
  value = module.eks.oidc_issuer_url
}

output "cluster_security_group_id" {
  value = module.eks.cluster_security_group_id
}

output "node_role_arn" {
  value = module.eks.node_role_arn
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "ecr_repository_arn" {
  value = module.ecr.repository_arn
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "private_subnets" {
  value = module.vpc.private_subnets
}

output "db_endpoint" {
  value     = module.rds.endpoint
  sensitive = true
}

output "db_port" {
  value = module.rds.port
}

output "db_name" {
  value = module.rds.database_name
}

output "db_security_group_id" {
  value = module.rds.security_group_id
}

output "use_aurora" {
  value = module.rds.use_aurora
}

output "db_user" {
  value     = module.rds.username
  sensitive = true
}

output "db_password" {
  value     = module.rds.password
  sensitive = true
}
