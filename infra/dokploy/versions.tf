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
  host    = local.dokploy.DOKPLOY_URL
  api_key = local.dokploy.DOKPLOY_API_KEY
}
