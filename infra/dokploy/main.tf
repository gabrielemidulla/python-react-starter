locals {
  registry_url = var.registry_username != null ? split("/", var.image_registry)[0] : null

  # Servers are registered by infra/platform; an unknown server_ip fails here.
  server_ids = { for server in data.dokploy_servers.deploy.servers : server.ip_address => server.id }

  environment_ids = merge(
    { production = data.dokploy_environment.production.id },
    { for name, env in dokploy_environment.main : name => env.id },
  )

  database_urls = {
    for name, postgres in dokploy_postgres.main : name => format(
      "postgresql+psycopg://%s:%s@%s:5432/%s",
      urlencode(postgres.database_user),
      urlencode(postgres.database_password),
      postgres.internal_host,
      postgres.database_name,
    )
  }
}

data "dokploy_servers" "deploy" {
  server_type = "deploy"
}

resource "dokploy_project" "main" {
  name = var.project_name
}

# Dokploy creates `production` with every project; the others are ours.
data "dokploy_environment" "production" {
  project_id = dokploy_project.main.id
  name       = "production"
}

resource "dokploy_environment" "main" {
  for_each = { for name, env in var.environments : name => env if name != "production" }

  project_id = dokploy_project.main.id
  name       = each.key
}

resource "dokploy_postgres" "main" {
  for_each = var.environments

  name              = "postgres"
  app_name          = "postgres"
  environment_id    = local.environment_ids[each.key]
  server_id         = local.server_ids[each.value.server_ip]
  docker_image      = "postgres:18-alpine"
  database_name     = var.project_name
  database_user     = var.project_name
  database_password = var.postgres_passwords[each.key]
  deploy_on_create  = true
}

# Applying a new image tag or env rolls the application out.
resource "dokploy_application" "backend" {
  for_each = var.environments

  name           = "backend"
  app_name       = "backend"
  environment_id = local.environment_ids[each.key]
  server_id      = local.server_ids[each.value.server_ip]
  source_type    = "docker"
  docker_image   = "${var.image_registry}/backend:${each.value.image_tag}"
  registry_url   = local.registry_url
  username       = var.registry_username
  password       = var.registry_password
  auto_deploy    = each.value.auto_deploy
  env = join("\n", [
    "DATABASE_URL=${local.database_urls[each.key]}",
    "LOG_LEVEL=${each.value.log_level}",
  ])
  deploy_on_create   = true
  redeploy_on_update = true
}

resource "dokploy_application" "frontend" {
  for_each = var.environments

  name               = "frontend"
  app_name           = "frontend"
  environment_id     = local.environment_ids[each.key]
  server_id          = local.server_ids[each.value.server_ip]
  source_type        = "docker"
  docker_image       = "${var.image_registry}/frontend:${each.value.image_tag}"
  registry_url       = local.registry_url
  username           = var.registry_username
  password           = var.registry_password
  auto_deploy        = each.value.auto_deploy
  deploy_on_create   = true
  redeploy_on_update = true
}

# One hostname per environment: Traefik sends /api to the backend and the
# rest to the frontend. The backend's /metrics stays private.
resource "dokploy_domain" "backend" {
  for_each = var.environments

  application_id   = dokploy_application.backend[each.key].id
  host             = each.value.domain
  path             = "/api"
  port             = 8000
  https            = each.value.https
  certificate_type = each.value.https ? "letsencrypt" : "none"
}

resource "dokploy_domain" "frontend" {
  for_each = var.environments

  application_id   = dokploy_application.frontend[each.key].id
  host             = each.value.domain
  path             = "/"
  port             = 80
  https            = each.value.https
  certificate_type = each.value.https ? "letsencrypt" : "none"
}
