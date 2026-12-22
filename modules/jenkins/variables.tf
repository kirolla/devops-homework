variable "namespace" {
  description = "Kubernetes namespace for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Jenkins Helm chart version"
  type        = string
  default     = "5.13.5"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "ecr_repo_arn" {
  description = "ARN of the ECR repository"
  type        = string
}

variable "github_token" {
  description = "GitHub Personal Access Token for Jenkins JCasC"
  type        = string
  sensitive   = true
}

variable "service_type" {
  description = "Jenkins controller service type"
  type        = string
  default     = "LoadBalancer"
}
