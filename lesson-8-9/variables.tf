variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "lesson-8-9"
}

variable "github_token" {
  description = "GitHub Personal Access Token for Jenkins"
  type        = string
  sensitive   = true
  default     = "dummy-token" # <--- Добавили значение по умолчанию
}

variable "django_secret_key" {
  description = "Django Secret Key"
  type        = string
  sensitive   = true
  default     = "django-insecure-change-me-in-production"
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
  default     = "mypassword"
}
