resource "hcloud_server" "main" {
  name        = "main"
  location    = "nbg1"
  server_type = local.hcloud_main_server_type
  image       = var.snapshot_id
}

resource "hcloud_server" "worker" {
  for_each    = local.worker_names
  name        = each.key
  location    = "nbg1"
  server_type = local.hcloud_worker_server_type
  image       = var.snapshot_id
}

module "talos_controlplane" {
  source             = "./modules/talos-controlplane"
  talos_ipv4_address = hcloud_server.main.ipv4_address
  talos_floating_ip  = hcloud_floating_ip.main.ip_address
}

module "talos_worker" {
  for_each                   = local.worker_names
  source                     = "./modules/talos-worker"
  talos_ipv4_address         = hcloud_server.worker[each.key].ipv4_address
  talos_client_configuration = module.talos_controlplane.client_configuration
  talos_cluster_secrets      = module.talos_controlplane.machine_secrets
  talos_controlplane_address = hcloud_floating_ip.main.ip_address
}

resource "terraform_data" "cluster_ready" {
  input = "healthy"
  depends_on = [
    module.talos_controlplane,
    module.talos_worker,
    hcloud_floating_ip_assignment.main,
    hcloud_firewall_attachment.main
  ]
}
