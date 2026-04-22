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

variable "talos_controlplane_address" {
  type = string
}

variable "talos_client_configuration" {
  type = any
}

variable "talos_cluster_secrets" {
  type = any
}
