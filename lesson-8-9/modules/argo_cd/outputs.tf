output "argocd_namespace" {
  description = "Kubernetes namespace where Argo CD is installed"
  value       = helm_release.argo_cd.namespace
}

output "argocd_release_name" {
  description = "Argo CD Helm release name"
  value       = helm_release.argo_cd.name
}

output "argocd_chart_version" {
  description = "Installed Argo CD chart version"
  value       = helm_release.argo_cd.version
}
