resource "kubectl_manifest" "storageclass_retain" {
  yaml_body = yamlencode({
    apiVersion           = "storage.k8s.io/v1"
    kind                 = "StorageClass"
    metadata             = { name = "hcloud-volumes-retain" }
    provisioner          = "csi.hetzner.cloud"
    reclaimPolicy        = local.postgres_reclaim_policy
    allowVolumeExpansion = true
  })
  depends_on = [helm_release.hcloud_csi]
}

resource "kubectl_manifest" "cnpg_cluster_dev" {
  yaml_body = yamlencode({
    apiVersion = "postgresql.cnpg.io/v1"
    kind       = "Cluster"
    metadata = {
      name      = "postgres"
      namespace = "dev"
    }
    spec = {
      instances = local.postgres_instances_dev
      storage = {
        storageClass = "hcloud-volumes-retain"
        size         = local.postgres_size_dev
      }
    }
  })
  server_side_apply = true
  force_conflicts   = false
  depends_on = [
    helm_release.cnpg,
    kubectl_manifest.storageclass_retain,
    kubectl_manifest.dev_namespace,
  ]
}

resource "kubectl_manifest" "cnpg_cluster_prod" {
  yaml_body = yamlencode({
    apiVersion = "postgresql.cnpg.io/v1"
    kind       = "Cluster"
    metadata = {
      name      = "postgres"
      namespace = "prod"
    }
    spec = {
      instances = local.postgres_instances_prod
      storage = {
        storageClass = "hcloud-volumes-retain"
        size         = local.postgres_size_prod
      }
    }
  })
  server_side_apply = true
  force_conflicts   = false
  depends_on = [
    helm_release.cnpg,
    kubectl_manifest.storageclass_retain,
    kubectl_manifest.prod_namespace,
  ]
}
