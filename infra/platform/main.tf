# What every service on this Dokploy shares: the SSH key and the servers.
# Applied once per Dokploy, not per service. Services (infra/dokploy) look the
# servers up by address.

locals {
  # Dotenv files are read as maps: KEY=value lines, without quotes or
  # `export`. Comments and blank lines are skipped.
  dokploy = {
    for kv in regexall("(?m)^([A-Za-z_][A-Za-z0-9_]*)=(.*)$", file("${path.root}/${var.dokploy_env_file}")) :
    kv[0] => trimspace(kv[1])
  }

  ssh_key_file = pathexpand(lookup(local.dokploy, "SSH_KEY_FILE", "~/.ssh/dokploy"))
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
