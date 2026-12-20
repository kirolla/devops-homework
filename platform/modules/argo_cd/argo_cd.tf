# --- Namespace для Argo CD ---
resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.namespace
  }
}

# --- Namespace для Django-приложения ---
resource "kubernetes_namespace" "app" {
  metadata {
    name = var.app_namespace
  }
}

# --- Argo CD Helm release ---
resource "helm_release" "argocd" {
  name       = "argocd"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version
  timeout    = 900

  set {
    name  = "server.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "configs.params.server\\.insecure"
    value = "true"
  }
}
