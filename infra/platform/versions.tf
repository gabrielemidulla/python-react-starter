terraform {
  required_version = ">= 1.9"

  required_providers {
    dokploy = {
      source  = "gabrielemidulla/dokploy"
      version = "~> 0.10.0"
    }
  }
}

provider "dokploy" {
  host    = var.dokploy_url
  api_key = var.dokploy_api_key
}
