locals {
  # Each environment's dotenv file as a map: KEY=value lines, without quotes
  # or `export`. Comments and blank lines are skipped.
  env = {
    for name, file_path in var.env_files : name => {
      for kv in regexall("(?m)^([A-Za-z_][A-Za-z0-9_]*)=(.*)$", file("${path.root}/${file_path}")) :
      kv[0] => trimspace(kv[1])
    }
  }

  # A server shared by several environments is registered once.
  servers = {
    for ip in distinct([for env in local.env : env.SERVER_IP]) :
    ip => [for env in local.env : env if env.SERVER_IP == ip][0]
  }

  environment_ids = merge(
    { production = data.dokploy_environment.production.id },
    { for name, env in dokploy_environment.this : name => env.id },
  )
}

resource "dokploy_ssh_key" "this" {
  name        = "terraform"
  description = "Used by Dokploy to log in to the servers. Managed by Terraform."
  private_key = file(pathexpand(var.ssh_key_file))
  public_key  = file(pathexpand("${var.ssh_key_file}.pub"))
}

# Creating a server also sets it up: Dokploy installs Docker and Traefik on
# it over SSH.
resource "dokploy_server" "this" {
  for_each = local.servers

  name        = each.key
  ip_address  = each.key
  port        = tonumber(lookup(each.value, "SERVER_PORT", "22"))
  username    = lookup(each.value, "SERVER_USER", "root")
  ssh_key_id  = dokploy_ssh_key.this.id
  server_type = "deploy"
}

resource "dokploy_project" "this" {
  name = var.project_name
}

# Dokploy creates `production` with every project; the others are ours.
data "dokploy_environment" "production" {
  project_id = dokploy_project.this.id
  name       = "production"
}

resource "dokploy_environment" "this" {
  for_each = { for name in keys(var.env_files) : name => name if name != "production" }

  project_id = dokploy_project.this.id
  name       = each.key
}

resource "dokploy_postgres" "this" {
  for_each = local.env

  name              = "postgres"
  app_name          = "postgres"
  environment_id    = local.environment_ids[each.key]
  server_id         = dokploy_server.this[each.value.SERVER_IP].id
  docker_image      = "postgres:18-alpine"
  database_name     = each.value.POSTGRES_DB
  database_user     = each.value.POSTGRES_USER
  database_password = each.value.POSTGRES_PASSWORD
  deploy_on_create  = true
}

resource "dokploy_application" "backend" {
  for_each = local.env

  name           = "backend"
  app_name       = "backend"
  environment_id = local.environment_ids[each.key]
  server_id      = dokploy_server.this[each.value.SERVER_IP].id
  source_type    = "docker"
  docker_image   = "${var.image_registry}/backend:${var.image_tags[each.key]}"
  env = join("\n", [
    format("DATABASE_URL=postgresql+psycopg://%s:%s@%s:5432/%s",
      urlencode(each.value.POSTGRES_USER), urlencode(each.value.POSTGRES_PASSWORD),
    dokploy_postgres.this[each.key].internal_host, each.value.POSTGRES_DB),
    "LOG_LEVEL=${lookup(each.value, "LOG_LEVEL", "INFO")}",
  ])
  # Applying a new image tag or env rolls it out.
  deploy_on_create   = true
  redeploy_on_update = true
}

resource "dokploy_application" "frontend" {
  for_each = local.env

  name               = "frontend"
  app_name           = "frontend"
  environment_id     = local.environment_ids[each.key]
  server_id          = dokploy_server.this[each.value.SERVER_IP].id
  source_type        = "docker"
  docker_image       = "${var.image_registry}/frontend:${var.image_tags[each.key]}"
  deploy_on_create   = true
  redeploy_on_update = true
}

# One hostname per environment: Traefik sends /api to the backend and the
# rest to the frontend. The backend's /metrics stays private.
resource "dokploy_domain" "backend" {
  for_each = local.env

  application_id   = dokploy_application.backend[each.key].id
  host             = each.value.DOMAIN
  path             = "/api"
  port             = 8000
  https            = each.value.HTTPS == "true"
  certificate_type = each.value.HTTPS == "true" ? "letsencrypt" : "none"
}

resource "dokploy_domain" "frontend" {
  for_each = local.env

  application_id   = dokploy_application.frontend[each.key].id
  host             = each.value.DOMAIN
  path             = "/"
  port             = 80
  https            = each.value.HTTPS == "true"
  certificate_type = each.value.HTTPS == "true" ? "letsencrypt" : "none"
}
