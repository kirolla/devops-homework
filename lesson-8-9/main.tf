module "vpc" {
  source       = "./modules/vpc"
  project_name = var.project_name
}

module "ecr" {
  source       = "./modules/ecr"
  project_name = var.project_name
  environment  = var.environment
}

module "eks" {
  source             = "./modules/eks"
  project_name       = var.project_name
  environment        = var.environment
  private_subnet_ids = module.vpc.private_subnet_ids
}

module "jenkins" {
  source        = "./modules/jenkins"
  project_name  = var.project_name
  environment   = var.environment
  vpc_id        = module.vpc.vpc_id
  subnet_id     = module.vpc.public_subnet_ids[0]
  instance_type = "t3.medium"
}

module "argo_cd" {
  source             = "./modules/argo_cd"
  project_name       = var.project_name
  environment        = var.environment
  cluster_name       = module.eks.cluster_name
  kubernetes_version = "1.31"
}
