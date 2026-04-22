resource "kubectl_manifest" "dev_namespace" {
  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Namespace"
    metadata   = { name = "dev" }
  })
  depends_on = [terraform_data.cluster_ready]
}

resource "kubectl_manifest" "prod_namespace" {
  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Namespace"
    metadata   = { name = "prod" }
  })
  depends_on = [terraform_data.cluster_ready]
}

resource "kubectl_manifest" "argocd_bootstrap" {
  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "bootstrap"
      namespace = "argocd"
    }
    spec = {
      project = "default"
      source = {
        repoURL        = local.manifests_repo
        targetRevision = "HEAD"
        path           = "argocd"
      }
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "argocd"
      }
      syncPolicy = {
        automated = {
          prune    = true
          selfHeal = true
        }
      }
    }
  })
  depends_on = [helm_release.argocd, kubectl_manifest.dev_namespace, kubectl_manifest.prod_namespace]
}
