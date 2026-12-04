variable "project_name" {
  description = "Name of the Dokploy project holding every environment."
  type        = string
  default     = "todo"
}

variable "env_files" {
  description = <<-EOT
    Dotenv file of each environment, relative to this directory. Each key
    becomes a Dokploy environment. See `.env.staging.example` at the root.
  EOT
  type        = map(string)
  default = {
    staging    = "../../.env.staging"
    production = "../../.env.prod"
  }
}

variable "image_registry" {
  description = "Where CD publishes the backend and frontend images."
  type        = string
}

variable "image_tags" {
  description = "Image tag each environment runs, keyed like env_files."
  type        = map(string)
}

variable "ssh_key_file" {
  description = <<-EOT
    Private key Dokploy logs in to the servers with. The public key is the
    same path plus `.pub`, and must be in each server's authorized_keys.
  EOT
  type        = string
  default     = "~/.ssh/dokploy"
}
