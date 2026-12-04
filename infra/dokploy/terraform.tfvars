image_registry = "ghcr.io/gabrielemidulla/python-react-starter"

# What each environment runs. Staging follows `latest`, which CD publishes on
# every push to `main`. To release to production, set its tag to the commit
# SHA running on staging, in a pull request: applying it rolls it out.
image_tags = {
  staging    = "latest"
  production = "latest"
}
