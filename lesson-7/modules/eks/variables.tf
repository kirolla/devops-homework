variable "cluster_name" {
  type    = string
  default = "django-eks-cluster"
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "ecr_repository_arn" {
  type = string
}