provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source = "./modules/vpc"

  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr
  azs          = var.azs
}

module "ecr" {
  source = "./modules/ecr"

  repository_name = var.ecr_repository_name
}

module "eks" {
  source = "./modules/eks"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version
  vpc_id          = module.vpc.vpc_id
  subnet_ids      = module.vpc.private_subnets

  node_instance_type = var.node_instance_type
  desired_size       = var.desired_size
  min_size           = var.min_size
  max_size           = var.max_size

  ecr_repository_arn = module.ecr.repository_arn
}

module "jenkins" {
  source = "./modules/jenkins"
  github_token = var.github_token

  providers = {
    kubernetes = kubernetes
    helm       = helm
  }

  jenkins_ecr_role_arn = module.eks.jenkins_ecr_role_arn

  depends_on = [
    module.eks
  ]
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
