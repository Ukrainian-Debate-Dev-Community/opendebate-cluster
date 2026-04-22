# Configuration for Talos node
ephemeral "talos_machine_configuration" "this" {
  machine_type       = "worker"
  cluster_endpoint   = "https://${var.talos_controlplane_address}:6443"
  cluster_name       = var.talos_cluster_name
  machine_secrets    = var.talos_cluster_secrets
  kubernetes_version = var.k8s_version
  config_patches = [
    yamlencode({
      machine = {
        kubelet = {
          extraArgs = {
            cloud-provider = "external"
          }
        }
      }
    }),
  ]
}

# Apply configuration after Talos starts (using 50000 port)
resource "talos_machine_configuration_apply" "this" {
  client_configuration           = var.talos_client_configuration
  machine_configuration_input_wo = ephemeral.talos_machine_configuration.this.machine_configuration
  node                           = var.talos_ipv4_address
}
