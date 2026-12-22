resource "helm_release" "argocd_apps" {
  name      = "argocd-apps"
  namespace = kubernetes_namespace.argocd.metadata[0].name
  chart     = "${path.module}/charts"
  timeout   = 300

  values = [
    yamlencode({
      applications = [
        {
          name                 = "django-app"
          namespace            = kubernetes_namespace.argocd.metadata[0].name
          project              = "default"
          repoURL              = var.git_repo_url
          targetRevision       = var.git_target_revision
          path                 = var.git_chart_path
          destinationServer    = "https://kubernetes.default.svc"
          destinationNamespace = kubernetes_namespace.app.metadata[0].name
        }
      ]
      repositories = [
        {
          name      = "devops-homework"
          namespace = kubernetes_namespace.argocd.metadata[0].name
          url       = var.git_repo_url
          type      = "git"
        }
      ]
    })
  ]

  depends_on = [helm_release.argocd]
}
