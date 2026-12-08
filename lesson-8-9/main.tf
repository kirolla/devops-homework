# --- Модуль S3 Backend ---
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "terraform-state-${var.project_name}-${random_id.suffix.hex}"
  table_name  = "terraform-locks"
}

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

# --- Секрет для Kaniko ---
resource "kubernetes_secret_v1" "kaniko_regcred" {
  metadata {
    name      = "regcred"
    namespace = "jenkins"
  }

  data = {
    ".dockerconfigjson" = jsonencode({
      auths = {
        "171379772789.dkr.ecr.eu-north-1.amazonaws.com" = {
          auth = "dummy-auth"
        }
      }
    })
  }

  type       = "kubernetes.io/dockerconfigjson"
  depends_on = [module.jenkins]
}
