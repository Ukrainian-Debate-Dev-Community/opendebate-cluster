variable "hcloud_token" {
  type      = string
  sensitive = true
}

variable "snapshot_id" {
  type        = string
  description = "Talos snapshot id that was previously uploaded with packer"
}

