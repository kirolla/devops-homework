# ============================================================================
# Infrastructure stack — VPC + ECR + EKS + RDS/Aurora
# ============================================================================

module "vpc" {
  source = "../modules/vpc"

  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr
  azs          = var.azs
}

module "ecr" {
  source = "../modules/ecr"

  repository_name = var.ecr_repository_name
}

module "eks" {
  source = "../modules/eks"

  cluster_name       = var.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnets
  ecr_repository_arn = module.ecr.repository_arn
  node_instance_type = var.node_instance_type
  desired_size       = var.desired_size
  min_size           = var.min_size
  max_size           = var.max_size

  eks_public_access_cidr = var.eks_public_access_cidr

  depends_on = [module.vpc]
}

module "rds" {
  source = "../modules/rds"

  name        = "${var.cluster_name}-db"
  environment = "dev"
  use_aurora  = var.use_aurora

  engine                 = var.use_aurora ? "aurora-postgresql" : "postgres"
  engine_version         = var.use_aurora ? "15.20" : "15.20"
  parameter_group_family = var.use_aurora ? "aurora-postgresql15" : "postgres15"
  instance_class         = var.use_aurora ? "db.t3.medium" : "db.t3.micro"
  allocated_storage      = 20
  multi_az               = false
  db_name                = var.db_name

  username = var.db_username
  password = var.db_password

  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  db_port             = 5432
  allowed_cidr_blocks         = []
  allowed_security_group_ids  = [module.eks.cluster_security_group_id]

  max_connections = "100"
  log_statement   = "all"
  work_mem        = "4096"

  skip_final_snapshot = true
  deletion_protection = false

  depends_on = [module.vpc]
}
