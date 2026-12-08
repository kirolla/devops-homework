# Здесь будут вызываться модули

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "terraform-state-${var.project_name}-${random_id.suffix.hex}"
  table_name  = "terraform-locks"
}

resource "random_id" "suffix" {
  byte_length = 4
}

# --- Вызов модуля VPC ---
module "vpc" {
  source       = "./modules/vpc"
  cluster_name = var.project_name
}

# --- Вызов модуля EKS ---
module "eks" {
  source       = "./modules/eks"
  cluster_name = var.project_name
  vpc_id       = module.vpc.vpc_id
  subnet_ids   = module.vpc.private_subnets
  depends_on   = [module.vpc]
}

# --- Вызов модуля ECR ---
module "ecr" {
  source   = "./modules/ecr"
  ecr_name = "${var.project_name}-ecr"
}

# --- Вызов модуля Jenkins ---
module "jenkins" {
  source       = "./modules/jenkins"
  cluster_name = var.project_name
  aws_region   = var.aws_region
  ecr_repo_arn = module.ecr.repository_arn
  github_token = var.github_token
  depends_on   = [module.eks]
}

# --- Вызов модуля Argo CD ---
module "argo_cd" {
  source       = "./modules/argo_cd"
  cluster_name = var.project_name
  depends_on   = [module.eks]
}

# --- Секрет для Django (создается в обход Argo CD) ---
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
