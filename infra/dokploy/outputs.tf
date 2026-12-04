output "urls" {
  description = "Address of the app in each environment."
  value = {
    for name, env in local.env :
    name => "${local.https[name] ? "https" : "http"}://${env.DOMAIN}"
  }
}

output "deploy_webhooks" {
  description = <<-EOT
    Deploy webhook of each app, in the environments with AUTO_DEPLOY=true. A
    POST to one redeploys that app; CD uses them after publishing images.
  EOT
  sensitive   = true
  value = {
    for name, enabled in local.auto_deploy : name => {
      for app, res in { backend = dokploy_application.backend, frontend = dokploy_application.frontend } :
      app => "${trimsuffix(trimsuffix(local.dokploy.DOKPLOY_URL, "/"), "/api")}/api/deploy/${res[name].refresh_token}"
    } if enabled
  }
}
