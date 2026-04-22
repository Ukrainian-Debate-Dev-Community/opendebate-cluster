resource "hcloud_firewall" "main" {
  name = "main"
  rule {
    direction = "in"
    protocol  = "icmp"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }

  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "80"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }

  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "443"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }

  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "6443"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }

  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "50000"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }

  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "any"
    source_ips = concat(
      ["${hcloud_server.main.ipv4_address}/32"],
      [for w in hcloud_server.worker : "${w.ipv4_address}/32"]
    )
  }

  rule {
    direction = "in"
    protocol  = "udp"
    port      = "any"
    source_ips = concat(
      ["${hcloud_server.main.ipv4_address}/32"],
      [for w in hcloud_server.worker : "${w.ipv4_address}/32"]
    )
  }
}

resource "hcloud_floating_ip" "main" {
  type          = "ipv4"
  home_location = "nbg1"
}

resource "hcloud_floating_ip_assignment" "main" {
  floating_ip_id = hcloud_floating_ip.main.id
  server_id      = hcloud_server.main.id
}

resource "hcloud_firewall_attachment" "main" {
  firewall_id = hcloud_firewall.main.id
  server_ids  = concat([hcloud_server.main.id], [for s in hcloud_server.worker : s.id])
}
