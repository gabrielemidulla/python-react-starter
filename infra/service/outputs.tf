output "urls" {
  description = "Address of the app in each environment."
  value = {
    for name, env in var.environments :
    name => "${env.https ? "https" : "http"}://${env.domain}"
  }
}

output "deploy_webhooks" {
  description = <<-EOT
    Deploy webhook of each app, in the environments with `auto_deploy`. A
    POST to one redeploys that app; CD uses them after publishing images.
  EOT
  sensitive   = true
  value = {
    for name, env in var.environments : name => {
      backend  = "${trimsuffix(var.dokploy_url, "/")}/api/deploy/${dokploy_application.backend[name].refresh_token}"
      frontend = "${trimsuffix(var.dokploy_url, "/")}/api/deploy/${dokploy_application.frontend[name].refresh_token}"
    } if env.auto_deploy
  }
}
