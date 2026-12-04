output "urls" {
  description = "Address of the app in each environment."
  value = {
    for name, env in local.env :
    name => "${local.https[name] ? "https" : "http"}://${env.DOMAIN}"
  }
}
