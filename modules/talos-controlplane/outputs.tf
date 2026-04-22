output "talos_config" {
  value       = data.talos_client_configuration.this.talos_config
  description = "Talos cluster config to apply locally"
  sensitive   = true
}

output "kubeconfig" {
  value       = talos_cluster_kubeconfig.this.kubeconfig_raw
  description = "Kubernetes config to apply locally"
  sensitive   = true
}

output "kubernetes_client_configuration" {
  value       = talos_cluster_kubeconfig.this.kubernetes_client_configuration
  description = "Fubeconfig for configuring the kubernetes/helm providers"
  sensitive   = true
}

output "client_configuration" {
  value     = talos_machine_secrets.this.client_configuration
  sensitive = true
}

output "machine_secrets" {
  value     = talos_machine_secrets.this.machine_secrets
  sensitive = true
}

output "summary" {
  value = {
    cluster = {
      name     = var.talos_cluster_name
      endpoint = "https://${var.talos_floating_ip}:6443"
    }
    versions = {
      talos      = var.talos_version
      kubernetes = var.k8s_version
    }
    node = {
      ip = var.talos_ipv4_address
    }
  }
}
