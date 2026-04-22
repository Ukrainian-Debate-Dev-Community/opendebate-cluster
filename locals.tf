locals {
  # TODO: change later
  nonprod_parent = "firstarcher.tech"
  domain_prod    = "cab.uadebate.com"

  subdomains = {
    dev    = "dev.${local.nonprod_parent}"
    argocd = "argocd.${local.nonprod_parent}"
  }

  manifests_repo            = "https://github.com/Ukrainian-Debate-Dev-Community/opendebate-k8s"
  postgres_reclaim_policy   = "Retain"
  postgres_size_prod        = "10Gi"
  postgres_size_dev         = "5Gi"
  postgres_instances_dev    = 1
  postgres_instances_prod   = 1
  hcloud_main_server_type   = "cx23"
  hcloud_worker_server_type = "cx23"
  worker_names              = toset(["worker1", "worker2"])
}
