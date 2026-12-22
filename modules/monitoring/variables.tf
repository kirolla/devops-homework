variable "namespace" {
  description = "Monitoring namespace"
  type        = string
  default     = "monitoring"
}

variable "grafana_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
}
