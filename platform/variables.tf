variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "cluster_name" {
  description = "EKS cluster name (from infrastructure stack)"
  type        = string
  default     = "final-project-eks"
}

variable "ecr_repo_arn" {
  description = "ECR repository ARN (from infrastructure stack)"
  type        = string
}

variable "github_token" {
  description = "GitHub Personal Access Token for Jenkins JCasC"
  type        = string
  sensitive   = true
}

variable "github_repo_url" {
  description = "GitHub repo URL (for Argo CD Application)"
  type        = string
  default     = "https://github.com/kirolla/devops-homework.git"
}

variable "git_target_revision" {
  description = "Git branch for Argo CD"
  type        = string
  default     = "final-project"
}

variable "git_chart_path" {
  description = "Path to Helm chart in repo"
  type        = string
  default     = "charts/django-app"
}

variable "grafana_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
}
