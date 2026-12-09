# --- Модуль S3 Backend ---


resource "random_id" "suffix" {
  byte_length = 4
}

# --- Модуль VPC ---
module "vpc" {
  source       = "./modules/vpc"
  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr
  azs          = var.azs
}

# --- Модуль ECR ---
module "ecr" {
  source          = "./modules/ecr"
  repository_name = var.ecr_repository_name
}

# --- Модуль EKS ---
module "eks" {
  source             = "./modules/eks"
  cluster_name       = var.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnets
  ecr_repository_arn = module.ecr.repository_arn
  node_instance_type = var.node_instance_type
  desired_size       = var.desired_size
  min_size           = var.min_size
  max_size           = var.max_size

  depends_on = [module.vpc]
}

# --- Модуль Jenkins ---
module "jenkins" {
  source       = "./modules/jenkins"
  cluster_name = var.cluster_name
  ecr_repo_arn = module.ecr.repository_arn
  github_token = var.github_token

  providers = {
    kubernetes = kubernetes
    helm       = helm
  }

  depends_on = [module.eks]
}

# --- Модуль Argo CD ---
module "argo_cd" {
  source       = "./modules/argo_cd"
  cluster_name = var.cluster_name

  providers = {
    kubernetes = kubernetes
    helm       = helm
  }

  depends_on = [module.eks]

  git_repo_url        = "https://github.com/kirolla/devops-homework.git"
  git_target_revision = "lesson-8-9"
  git_chart_path      = "lesson-8-9/charts/django-app"
}

# --- Секрет для Django ---
resource "kubernetes_secret_v1" "django_secret" {
  metadata {
    name      = "django-app"
    namespace = "django"
  }

  data = {
    DJANGO_SECRET_KEY = var.django_secret_key
    DB_PASSWORD       = var.db_password
  }

  type = "Opaque"

  depends_on = [module.argo_cd]
}


# --- Секрет для доступа Argo CD к приватному GitHub ---
resource "kubernetes_secret_v1" "argocd_repo_secret" {
  metadata {
    name      = "repo-devops-homework"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type     = "git"
    url      = "https://github.com/kirolla/devops-homework.git"
    username = "git"
    password = var.github_token
  }

  type = "Opaque"

  depends_on = [module.argo_cd]
}

# --- Модуль RDS / Aurora ---
module "rds" {
  source = "./modules/rds"

  name        = "${var.cluster_name}-db"
  environment = "dev"
  use_aurora  = var.use_aurora

  # Engine
  engine                 = var.use_aurora ? "aurora-postgresql" : "postgres"
  engine_version         = var.use_aurora ? "15.4" : "15.4"
  parameter_group_family = var.use_aurora ? "aurora-postgresql15" : "postgres15"
  instance_class         = var.use_aurora ? "db.t3.medium" : "db.t3.micro"
  allocated_storage      = 20
  multi_az               = false
  db_name                = "appdb"

  # Credentials
  username = var.db_username
  password = var.db_password

  # Network
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  db_port             = 5432
  allowed_cidr_blocks = [var.vpc_cidr]

  # Parameter group
  max_connections = "100"
  log_statement   = "all"
  work_mem        = "4MB"

  # Lifecycle (навчальне середовище)
  skip_final_snapshot = true
  deletion_protection = false

  depends_on = [module.vpc]
}
