provider "aws" {
  region = "eu-north-1"
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  vpc_name           = "lesson-7-vpc"
}

module "ecr" {
  source          = "./modules/ecr"
  repository_name = "django-app"
}

module "eks" {
  source       = "./modules/eks"
  cluster_name = "django-eks-cluster"
  vpc_id       = module.vpc.vpc_id
  subnet_ids   = module.vpc.private_subnet_ids
  ecr_repository_arn = module.ecr.repository_arn
}
