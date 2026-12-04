variable "dokploy_url" {
  description = "Address of Dokploy, e.g. https://dokploy.example.com."
  type        = string
}

variable "dokploy_api_key" {
  description = "Created in Dokploy under Settings > Profile > API/CLI."
  type        = string
  sensitive   = true
}

variable "project_name" {
  description = <<-EOT
    Name of the Dokploy project holding every environment. Also the name of
    each environment's database and of its user.
  EOT
  type        = string
  default     = "todo"
}

variable "image_registry" {
  description = "Where CD publishes the backend and frontend images."
  type        = string
}

variable "registry_username" {
  description = "Only for private images: a user that can pull them."
  type        = string
  default     = null
}

variable "registry_password" {
  description = <<-EOT
    Only for private images: a token that can pull them (on GHCR, a classic
    token with only the read:packages scope).
  EOT
  type        = string
  default     = null
  sensitive   = true
}

variable "environments" {
  description = <<-EOT
    The environments of the service, by name. Each becomes a Dokploy
    environment.

    - image_tag: tag of the backend and frontend images it runs.
    - server_ip: address of one of the servers registered by infra/platform.
    - domain: public hostname; /api goes to the backend, the rest to the
      frontend.
    - https: gets a Let's Encrypt certificate, so `domain` must point at the
      server.
    - auto_deploy: whether CD redeploys it after publishing new images. Only
      for environments that follow a moving tag such as `latest`.
  EOT
  type = map(object({
    image_tag   = string
    server_ip   = string
    domain      = string
    https       = optional(bool, true)
    auto_deploy = optional(bool, false)
    log_level   = optional(string, "INFO")
  }))
}

variable "postgres_passwords" {
  description = "Password of each environment's database, keyed like `environments`."
  type        = map(string)
  sensitive   = true
}
