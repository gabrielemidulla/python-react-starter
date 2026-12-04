variable "dokploy_env_file" {
  description = <<-EOT
    Dotenv file with the Dokploy URL and API key and the SSH key, relative to
    this directory. See `.env.dokploy.example`.
  EOT
  type        = string
  default     = "../../.env.dokploy"
}

variable "servers" {
  description = <<-EOT
    Servers the services run on, keyed by the address Dokploy reaches them at
    (e.g. a Tailscale IP). Services pick one with SERVER_IP.
  EOT
  type = map(object({
    username = optional(string, "root")
    port     = optional(number, 22)
  }))
}
