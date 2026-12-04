# What every service on this Dokploy shares: the SSH key and the servers.
# Applied once per Dokploy, not per service. Services (infra/service) look the
# servers up by address.

locals {
  ssh_key_file = pathexpand(var.ssh_key_file)
}

resource "dokploy_ssh_key" "main" {
  name        = "terraform"
  description = "Used by Dokploy to log in to the servers. Managed by Terraform."
  private_key = file(local.ssh_key_file)
  public_key  = file("${local.ssh_key_file}.pub")
}

# Creating a server also sets it up: Dokploy installs Docker and Traefik on
# it over SSH.
resource "dokploy_server" "main" {
  for_each = var.servers

  name        = each.key
  ip_address  = each.key
  port        = each.value.port
  username    = each.value.username
  ssh_key_id  = dokploy_ssh_key.main.id
  server_type = "deploy"
}
