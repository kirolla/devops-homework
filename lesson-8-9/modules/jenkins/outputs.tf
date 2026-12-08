output "namespace" {
  description = "Jenkins Kubernetes namespace"
  value       = kubernetes_namespace_v1.jenkins.metadata[0].name
}

output "service_name" {
  description = "Jenkins Kubernetes service"
  value       = "jenkins"
}

output "storage_class" {
  description = "Storage class used by Jenkins"
  value       = kubernetes_storage_class_v1.gp3.metadata[0].name
}
