variable "project_name" {
  description = "Name of the Dokploy project holding every environment."
  type        = string
  default     = "todo"
}

variable "dokploy_env_file" {
  description = <<-EOT
    Dotenv file with the Dokploy URL and API key, the SSH key and the registry
    credentials, relative to this directory. See `.env.dokploy.example`.
  EOT
  type        = string
  default     = "../../.env.dokploy"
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
