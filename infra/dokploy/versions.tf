terraform {
  required_version = ">= 1.9"

  required_providers {
    dokploy = {
      source  = "gabrielemidulla/dokploy"
      version = "~> 0.9.0"
    }
  }
}

# Reads DOKPLOY_URL and DOKPLOY_API_KEY from the environment, like the
# Dokploy MCP server, so the API key never sits in a file here.
provider "dokploy" {}
