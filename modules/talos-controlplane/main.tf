# Generate secrets for talos
resource "talos_machine_secrets" "this" {
  talos_version = var.talos_version
}

# Configuration for local machine (~/.talos/config) to authenticate later
data "talos_client_configuration" "this" {
  cluster_name         = var.talos_cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  nodes                = [var.talos_ipv4_address]
  endpoints            = [var.talos_ipv4_address]
}


# Configuration for Talos node
ephemeral "talos_machine_configuration" "this" {
  machine_type       = "controlplane"
  cluster_endpoint   = "https://${var.talos_floating_ip}:6443"
  cluster_name       = var.talos_cluster_name
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  kubernetes_version = var.k8s_version
  config_patches = [
    yamlencode({
      machine = {
        kubelet = {
          extraArgs = {
            cloud-provider = "external"
          }
        }
        network = {
          interfaces = [{
            interface = "eth0"
            addresses = ["${var.talos_floating_ip}/32"]
          }]
        }
      }
    }),
  ]
}

# Apply configuration after Talos starts (using 50000 port)
resource "talos_machine_configuration_apply" "this" {
  client_configuration           = talos_machine_secrets.this.client_configuration
  machine_configuration_input_wo = ephemeral.talos_machine_configuration.this.machine_configuration
  node                           = var.talos_ipv4_address
}

# Talos machine bootstrap (says to start kubernetes after applying configuration)
resource "talos_machine_bootstrap" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  depends_on = [
    talos_machine_configuration_apply.this
  ]
  node = var.talos_ipv4_address
}

# Fetch cluster config after bootstrapping cluster
resource "talos_cluster_kubeconfig" "this" {
  depends_on = [
    talos_machine_bootstrap.this,
  ]
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.talos_ipv4_address
}
