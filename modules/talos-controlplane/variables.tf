variable "talos_version" {
  type        = string
  description = "Talos image version that will be deployed"
  default     = "v1.12.6"
}

variable "k8s_version" {
  type        = string
  description = "Kubernetes version over Talos"
  default     = "1.35.3"
}

variable "talos_cluster_name" {
  type    = string
  default = "talos-cluster"
}

variable "talos_ipv4_address" {
  type = string
}

variable "talos_floating_ip" {
  type        = string
  description = "Hetzner Floating IP bound on eth0 for external ingress"
}
