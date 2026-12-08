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

variable "jenkins_ecr_role_arn" {
  description = "IAM role ARN for Jenkins agents to access ECR"
  type        = string
}

variable "github_token" {
  description = "GitHub Personal Access Token for Jenkins JCasC"
  type        = string
  sensitive   = true
}
