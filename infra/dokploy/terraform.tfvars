image_registry = "ghcr.io/gabrielemidulla/python-react-starter"

# Staging follows `latest`, which CD publishes and deploys on every push to
# `main`. To release to production, set its `image_tag` to the one staging
# runs, `sha-<full commit SHA>`, in a pull request: applying it rolls it out.
environments = {
  staging = {
    image_tag   = "latest"
    server_ip   = "100.64.0.1"
    domain      = "staging.example.com"
    auto_deploy = true
  }
  production = {
    image_tag = "latest"
    server_ip = "100.64.0.1"
    domain    = "example.com"
  }
}
