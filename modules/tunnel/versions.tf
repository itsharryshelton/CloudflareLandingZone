terraform {
  required_version = ">= 1.12.0"

  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
      # Higher than the ~> 5.7 most modules take, deliberately. Before 5.27.0 the
      # provider did not read a Mesh node's `ha` back from Cloudflare, so a node
      # with ha = true could show drift on every plan, and since `ha` forces
      # replacement, that drift would destroy and recreate the node each apply.
      version = "~> 5.27"
    }
  }
}
