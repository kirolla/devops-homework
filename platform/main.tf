# ============================================================================
# Platform stack — Jenkins + Argo CD + Monitoring
# ============================================================================

module "jenkins" {
  source = "../modules/jenkins"

  namespace    = "jenkins"
  cluster_name = var.cluster_name
  ecr_repo_arn = var.ecr_repo_arn
  github_token = var.github_token
  service_type = "ClusterIP"
}

module "argo_cd" {
  source = "../modules/argo_cd"

  namespace           = "argocd"
  cluster_name        = var.cluster_name
  git_repo_url        = var.github_repo_url
  git_target_revision = var.git_target_revision
  git_chart_path      = var.git_chart_path
}

module "monitoring" {
  source = "../modules/monitoring"

  namespace        = "monitoring"
  grafana_password = var.grafana_password

  depends_on = [module.argo_cd]
}
