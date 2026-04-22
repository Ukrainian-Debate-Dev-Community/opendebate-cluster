provider "hcloud" {
  token = var.hcloud_token
}

provider "helm" {
  kubernetes = {
    host                   = "https://${hcloud_floating_ip.main.ip_address}:6443"
    client_certificate     = base64decode(module.talos_controlplane.kubernetes_client_configuration.client_certificate)
    client_key             = base64decode(module.talos_controlplane.kubernetes_client_configuration.client_key)
    cluster_ca_certificate = base64decode(module.talos_controlplane.kubernetes_client_configuration.ca_certificate)
  }
}

provider "kubectl" {
  host                   = "https://${hcloud_floating_ip.main.ip_address}:6443"
  client_certificate     = base64decode(module.talos_controlplane.kubernetes_client_configuration.client_certificate)
  client_key             = base64decode(module.talos_controlplane.kubernetes_client_configuration.client_key)
  cluster_ca_certificate = base64decode(module.talos_controlplane.kubernetes_client_configuration.ca_certificate)
  load_config_file       = false
}
