locals {
  # Dotenv files are read as maps: KEY=value lines, without quotes or
  # `export`. Comments and blank lines are skipped.
  dotenv_line = "(?m)^([A-Za-z_][A-Za-z0-9_]*)=(.*)$"

  dokploy = {
    for kv in regexall(local.dotenv_line, file("${path.root}/${var.dokploy_env_file}")) :
    kv[0] => trimspace(kv[1])
  }

  env = {
    for name, file_path in var.env_files : name => {
      for kv in regexall(local.dotenv_line, file("${path.root}/${file_path}")) :
      kv[0] => trimspace(kv[1])
    }
  }

  # Credentials for private images; null (no login) when left empty.
  registry_username = lookup(local.dokploy, "REGISTRY_USERNAME", "") != "" ? local.dokploy.REGISTRY_USERNAME : null
  registry_password = lookup(local.dokploy, "REGISTRY_PASSWORD", "") != "" ? local.dokploy.REGISTRY_PASSWORD : null
  registry_url      = local.registry_username != null ? split("/", var.image_registry)[0] : null

  https       = { for name, env in local.env : name => env.HTTPS == "true" }
  auto_deploy = { for name, env in local.env : name => lookup(env, "AUTO_DEPLOY", "false") == "true" }

  # Servers are registered by infra/platform; an unknown SERVER_IP fails here.
  server_ids = { for server in data.dokploy_servers.deploy.servers : server.ip_address => server.id }

  environment_ids = merge(
    { production = data.dokploy_environment.production.id },
    { for name, env in dokploy_environment.main : name => env.id },
  )

  database_urls = {
    for name, env in local.env : name => format(
      "postgresql+psycopg://%s:%s@%s:5432/%s",
      urlencode(env.POSTGRES_USER),
      urlencode(env.POSTGRES_PASSWORD),
      dokploy_postgres.main[name].internal_host,
      env.POSTGRES_DB,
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
  for_each = { for name in keys(var.env_files) : name => name if name != "production" }

  project_id = dokploy_project.main.id
  name       = each.key
}

resource "dokploy_postgres" "main" {
  for_each = local.env

  name              = "postgres"
  app_name          = "postgres"
  environment_id    = local.environment_ids[each.key]
  server_id         = local.server_ids[each.value.SERVER_IP]
  docker_image      = "postgres:18-alpine"
  database_name     = each.value.POSTGRES_DB
  database_user     = each.value.POSTGRES_USER
  database_password = each.value.POSTGRES_PASSWORD
  deploy_on_create  = true
}

# Applying a new image tag or env rolls the application out.
resource "dokploy_application" "backend" {
  for_each = local.env

  name           = "backend"
  app_name       = "backend"
  environment_id = local.environment_ids[each.key]
  server_id      = local.server_ids[each.value.SERVER_IP]
  source_type    = "docker"
  docker_image   = "${var.image_registry}/backend:${var.image_tags[each.key]}"
  registry_url   = local.registry_url
  username       = local.registry_username
  password       = local.registry_password
  auto_deploy    = local.auto_deploy[each.key]
  env = join("\n", [
    "DATABASE_URL=${local.database_urls[each.key]}",
    "LOG_LEVEL=${lookup(each.value, "LOG_LEVEL", "INFO")}",
  ])
  deploy_on_create   = true
  redeploy_on_update = true
}

resource "dokploy_application" "frontend" {
  for_each = local.env

  name               = "frontend"
  app_name           = "frontend"
  environment_id     = local.environment_ids[each.key]
  server_id          = local.server_ids[each.value.SERVER_IP]
  source_type        = "docker"
  docker_image       = "${var.image_registry}/frontend:${var.image_tags[each.key]}"
  registry_url       = local.registry_url
  username           = local.registry_username
  password           = local.registry_password
  auto_deploy        = local.auto_deploy[each.key]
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
  https            = local.https[each.key]
  certificate_type = local.https[each.key] ? "letsencrypt" : "none"
}

resource "dokploy_domain" "frontend" {
  for_each = local.env

  application_id   = dokploy_application.frontend[each.key].id
  host             = each.value.DOMAIN
  path             = "/"
  port             = 80
  https            = local.https[each.key]
  certificate_type = local.https[each.key] ? "letsencrypt" : "none"
}
