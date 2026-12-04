image_registry = "ghcr.io/gabrielemidulla/python-react-starter"

# What each environment runs. Staging follows `latest`, which CD publishes and
# deploys on every push to `main`. To release to production, set its tag to
# the one staging runs, `sha-<full commit SHA>`, in a pull request: applying
# it rolls it out.
image_tags = {
  staging    = "latest"
  production = "latest"
}
