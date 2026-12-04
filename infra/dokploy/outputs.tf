output "urls" {
  description = "Address of the app in each environment."
  value = {
    for name, env in local.env :
    name => "${env.HTTPS == "true" ? "https" : "http"}://${env.DOMAIN}"
  }
}
