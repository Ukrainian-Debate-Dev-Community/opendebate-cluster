output "cluster" {
  value = {
    control_plane = {
      id       = hcloud_server.main.id
      name     = hcloud_server.main.name
      ipv4     = hcloud_server.main.ipv4_address
      ipv6     = hcloud_server.main.ipv6_address
      type     = hcloud_server.main.server_type
      location = hcloud_server.main.location
      status   = hcloud_server.main.status
    }
    endpoints = {
      public     = hcloud_floating_ip.main.ip_address
      kubernetes = "https://${hcloud_server.main.ipv4_address}:6443"
      talos      = "${hcloud_server.main.ipv4_address}:50000"
      subdomains = { for name, host in local.subdomains : name => "https://${host}" }
      prod       = "https://${local.domain_prod}"
    }
    access_commands = {
      kubectl  = "kubectl --server=https://${hcloud_server.main.ipv4_address}:6443"
      talosctl = "talosctl --nodes ${module.talos_controlplane.summary.node.ip} --endpoints ${hcloud_server.main.ipv4_address}"
    }
    versions = {
      talos         = module.talos_controlplane.summary.versions.talos
      kubernetes    = module.talos_controlplane.summary.versions.kubernetes
      argocd        = helm_release.argocd.version
      cert_manager  = helm_release.cert_manager.version
      envoy_gateway = helm_release.envoy_gateway.version
      cnpg          = helm_release.cnpg.version
      hcloud_ccm    = helm_release.hcloud_ccm.version
      hcloud_csi    = helm_release.hcloud_csi.version
    }
    storage = {
      storageclass       = "hcloud-volumes-retain"
      reclaim_policy     = "Retain"
      provisioner        = "csi.hetzner.cloud"
      postgres_size_dev  = local.postgres_size_dev
      postgres_size_prod = local.postgres_size_prod
    }
    firewall = {
      name = hcloud_firewall.main.name
      rules = { for rule in hcloud_firewall.main.rule :
      join(",", rule.source_ips) => "${rule.direction} ${rule.protocol}${rule.port != "" ? ":${rule.port}" : ""}"... }
    }
  }
}

output "floating_ip" {
  value       = hcloud_floating_ip.main.ip_address
  description = "Stable public IP — point DNS A records here"
}

output "talos_config" {
  value       = module.talos_controlplane.talos_config
  description = "Talos cluster config to apply locally"
  sensitive   = true
}

output "kube_config" {
  value       = module.talos_controlplane.kubeconfig
  description = "Kubernetes config to apply locally"
  sensitive   = true
}
