resource "kubectl_manifest" "envoy_proxy_config" {
  yaml_body = yamlencode({
    apiVersion = "gateway.envoyproxy.io/v1alpha1"
    kind       = "EnvoyProxy"
    metadata = {
      name      = "config"
      namespace = "envoy-gateway-system"
    }
    spec = {
      provider = {
        type = "Kubernetes"
        kubernetes = {
          envoyService = {
            type = "NodePort"
            patch = {
              type = "StrategicMerge"
              value = {
                spec = {
                  externalIPs = [hcloud_floating_ip.main.ip_address]
                }
              }
            }
          }
          envoyDeployment = {
            pod = {
              affinity = {
                nodeAffinity = {
                  requiredDuringSchedulingIgnoredDuringExecution = {
                    nodeSelectorTerms = [{
                      matchExpressions = [{
                        key      = "node-role.kubernetes.io/control-plane"
                        operator = "Exists"
                      }]
                    }]
                  }
                }
              }
              tolerations = [{
                key      = "node-role.kubernetes.io/control-plane"
                operator = "Exists"
                effect   = "NoSchedule"
              }]
            }
          }
        }
      }
    }
  })
  depends_on = [helm_release.envoy_gateway]
}

resource "kubectl_manifest" "gateway_class" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "GatewayClass"
    metadata = {
      name = "eg"
    }
    spec = {
      controllerName = "gateway.envoyproxy.io/gatewayclass-controller"
      parametersRef = {
        group     = "gateway.envoyproxy.io"
        kind      = "EnvoyProxy"
        name      = "config"
        namespace = "envoy-gateway-system"
      }
    }
  })
  depends_on = [kubectl_manifest.envoy_proxy_config]
}

resource "kubectl_manifest" "tls_certificate" {
  for_each = local.subdomains
  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "Certificate"
    metadata = {
      name      = "${each.key}-tls"
      namespace = "argocd"
    }
    spec = {
      secretName = "${each.key}-tls"
      issuerRef = {
        name = "letsencrypt-dev"
        kind = "ClusterIssuer"
      }
      dnsNames = [each.value]
    }
  })
  depends_on = [kubectl_manifest.letsencrypt_issuer, helm_release.argocd, time_sleep.cert_manager_webhook_ready]
}

resource "kubectl_manifest" "tls_certificate_prod" {
  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "Certificate"
    metadata = {
      name      = "prod-tls"
      namespace = "argocd"
    }
    spec = {
      secretName = "prod-tls"
      issuerRef = {
        name = "letsencrypt-dev"
        kind = "ClusterIssuer"
      }
      dnsNames = [local.domain_prod]
    }
  })
  depends_on = [kubectl_manifest.letsencrypt_issuer, helm_release.argocd, time_sleep.cert_manager_webhook_ready]
}

resource "kubectl_manifest" "gateway" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"
    metadata = {
      name      = "eg"
      namespace = "argocd"
    }
    spec = {
      gatewayClassName = "eg"
      listeners = concat(
        flatten([
          for name, host in local.subdomains : [
            {
              name     = "http-${name}"
              protocol = "HTTP"
              port     = 80
              hostname = host
              allowedRoutes = {
                namespaces = { from = "All" }
              }
            },
            {
              name     = "https-${name}"
              protocol = "HTTPS"
              port     = 443
              hostname = host
              tls = {
                mode = "Terminate"
                certificateRefs = [{
                  kind      = "Secret"
                  name      = "${name}-tls"
                  namespace = "argocd"
                }]
              }
              allowedRoutes = {
                namespaces = { from = "All" }
              }
            }
          ]
        ]),
        [
          {
            name     = "http-prod"
            protocol = "HTTP"
            port     = 80
            hostname = local.domain_prod
            allowedRoutes = {
              namespaces = { from = "All" }
            }
          },
          {
            name     = "https-prod"
            protocol = "HTTPS"
            port     = 443
            hostname = local.domain_prod
            tls = {
              mode = "Terminate"
              certificateRefs = [{
                kind      = "Secret"
                name      = "prod-tls"
                namespace = "argocd"
              }]
            }
            allowedRoutes = {
              namespaces = { from = "All" }
            }
          }
        ]
      )
    }
  })
  depends_on = [kubectl_manifest.gateway_class, kubectl_manifest.tls_certificate, kubectl_manifest.tls_certificate_prod]
}

resource "kubectl_manifest" "http_route" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = "argocd-server"
      namespace = "argocd"
    }
    spec = {
      parentRefs = [
        {
          name        = "eg"
          namespace   = "argocd"
          sectionName = "https-argocd"
        }
      ]
      hostnames = [local.subdomains.argocd]
      rules = [
        {
          backendRefs = [{
            name = "argocd-server"
            port = 80
          }]
        }
      ]
    }
  })
  depends_on = [kubectl_manifest.gateway]
}

resource "kubectl_manifest" "http_to_https_redirect" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = "http-to-https"
      namespace = "argocd"
    }
    spec = {
      parentRefs = concat(
        [for name, _ in local.subdomains : {
          name        = "eg"
          namespace   = "argocd"
          sectionName = "http-${name}"
        }],
        [{ name = "eg", namespace = "argocd", sectionName = "http-prod" }]
      )
      rules = [
        {
          filters = [{
            type = "RequestRedirect"
            requestRedirect = {
              scheme     = "https"
              statusCode = 301
            }
          }]
        }
      ]
    }
  })
  depends_on = [kubectl_manifest.gateway]
}
