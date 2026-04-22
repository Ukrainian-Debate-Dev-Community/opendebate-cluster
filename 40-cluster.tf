# hcloud API token (used by CCM and CSI to manage volumes and nodes)
resource "kubectl_manifest" "hcloud_secret" {
  depends_on = [terraform_data.cluster_ready]
  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Secret"
    metadata = {
      name      = "hcloud"
      namespace = "kube-system"
    }
    stringData = {
      token = var.hcloud_token
    }
  })
}

# Cloud controller manager (labels nodes with hcloud metadata, required by CSI)
resource "helm_release" "hcloud_ccm" {
  name       = "hcloud-cloud-controller-manager"
  repository = "https://charts.hetzner.cloud"
  chart      = "hcloud-cloud-controller-manager"
  namespace  = "kube-system"
  atomic     = true
  set = [
    { name = "networking.enabled", value = "false" }
  ]
  depends_on = [kubectl_manifest.hcloud_secret]
}

# CSI driver (provisions Hetzner Volumes as Kubernetes PersistentVolumes)
resource "helm_release" "hcloud_csi" {
  name       = "hcloud-csi"
  repository = "https://charts.hetzner.cloud"
  chart      = "hcloud-csi"
  namespace  = "kube-system"
  atomic     = true
  depends_on = [helm_release.hcloud_ccm]
}

# CNPG operator (manages PostgreSQL clusters as Kubernetes resources)
resource "helm_release" "cnpg" {
  name             = "cloudnative-pg"
  repository       = "https://cloudnative-pg.github.io/charts"
  chart            = "cloudnative-pg"
  namespace        = "cnpg-system"
  create_namespace = true
  atomic           = true
  depends_on       = [terraform_data.cluster_ready]
}


resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  namespace        = "argocd"
  create_namespace = true
  atomic           = true
  set = [
    {
      name  = "configs.params.server\\.insecure"
      value = "true"
    }
  ]
  depends_on = [terraform_data.cluster_ready]
}

resource "helm_release" "envoy_gateway" {
  name             = "envoy-gateway"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  version          = "1.7.3"
  namespace        = "envoy-gateway-system"
  create_namespace = true
  atomic           = true
  depends_on       = [terraform_data.cluster_ready]
}

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "oci://quay.io/jetstack/charts"
  chart            = "cert-manager"
  version          = "v1.20.2"
  namespace        = "cert-manager"
  create_namespace = true
  atomic           = true
  set = [
    { name = "crds.enabled", value = "true" },
    { name = "config.apiVersion", value = "controller.config.cert-manager.io/v1alpha1" },
    { name = "config.kind", value = "ControllerConfiguration" },
    { name = "config.enableGatewayAPI", value = "true" }
  ]
  depends_on = [helm_release.envoy_gateway]
}

resource "time_sleep" "cert_manager_webhook_ready" {
  depends_on      = [helm_release.cert_manager]
  create_duration = "60s"
}

resource "kubectl_manifest" "letsencrypt_issuer" {
  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata = {
      name = "letsencrypt-dev"
    }
    spec = {
      acme = {
        server = "https://acme-v02.api.letsencrypt.org/directory"
        email  = "xonwing@gmail.com"
        privateKeySecretRef = {
          name = "letsencrypt-dev-private-key"
        }
        solvers = [{
          http01 = {
            gatewayHTTPRoute = {
              parentRefs = [{
                group     = "gateway.networking.k8s.io"
                kind      = "Gateway"
                name      = "eg"
                namespace = "argocd"
              }]
            }
          }
        }]
      }
    }
  })
  depends_on = [time_sleep.cert_manager_webhook_ready]
}
