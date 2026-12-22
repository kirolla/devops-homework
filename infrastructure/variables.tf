variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "final-project-eks"
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.32"
}

variable "eks_public_access_cidr" {
  description = "CIDR для доступа к EKS API (для prod — ваш IP/32)"
  type        = string
  default     = "127.0.0.1/32"

  validation {
    condition     = var.eks_public_access_cidr != "0.0.0.0/0"
    error_message = "eks_public_access_cidr не должен быть 0.0.0.0/0. Укажите IP администратора с маской /32."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Availability Zones"
  type        = list(string)
  default     = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
}

variable "ecr_repository_name" {
  description = "ECR repository name"
  type        = string
  default     = "django-app"
}

variable "node_instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "desired_size" {
  description = "Desired number of nodes"
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Minimum number of nodes"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of nodes"
  type        = number
  default     = 3
}

variable "use_aurora" {
  description = "Use Aurora cluster instead of plain RDS"
  type        = bool
  default     = false
}

variable "db_username" {
  description = "Master username for RDS"
  type        = string
  default     = "dbadmin"
}

variable "db_password" {
  description = "Database master password"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Initial database name"
  type        = string
  default     = "appdb"
}
