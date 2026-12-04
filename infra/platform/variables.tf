variable "dokploy_url" {
  description = "Address of Dokploy, e.g. https://dokploy.example.com."
  type        = string
}

variable "dokploy_api_key" {
  description = "Created in Dokploy under Settings > Profile > API/CLI."
  type        = string
  sensitive   = true
}

variable "ssh_key_file" {
  description = <<-EOT
    Private key Dokploy logs in to the servers with. Its `.pub`, next to it,
    must be in each server's authorized_keys.
  EOT
  type        = string
  default     = "~/.ssh/dokploy"
}

variable "servers" {
  description = <<-EOT
    Servers the services run on, keyed by the address Dokploy reaches them at
    (e.g. a Tailscale IP). Services pick one with `server_ip`.
  EOT
  type = map(object({
    username = optional(string, "root")
    port     = optional(number, 22)
  }))
}
