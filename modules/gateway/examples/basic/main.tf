# Minimal usage example, and the fixture module CI plans offline.
#
# CI plans this with a dummy API token, so it must stay offline-plannable: no
# data sources, and every input a literal. The IDs are placeholders from no real
# account; keep them that way so the example stays customer-agnostic.

terraform {
  required_version = ">= 1.12.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.7"
    }
  }
}

# Reads CLOUDFLARE_API_TOKEN. An offline plan only creates, so it is never used.
provider "cloudflare" {}

module "gateway" {
  source = "../.."

  account_id = "0123456789abcdef0123456789abcdef"

  # At least one policy per builder, so the per-type action and selector checks
  # all run.
  # Precedences are unique account-wide, as Cloudflare requires.
  policies = [
    {
      name       = "Block security threats"
      type       = "dns"
      action     = "block"
      precedence = 10
      match = {
        security_category_ids = [68, 80]
      }
      settings = {
        block_page_enabled = true
      }
    },
    {
      name       = "Block outbound SMTP"
      type       = "network"
      action     = "block"
      precedence = 20
      match = {
        destination_ports = [25]
        protocols         = ["tcp"]
      }
    },
    {
      name       = "Block executable downloads"
      type       = "http"
      action     = "block"
      precedence = 30
      match = {
        download_file_types = ["exe"]
      }
    },
    {
      # A Gateway list referenced by UUID - the zerotrust_list module's id output.
      name       = "Block listed domains"
      type       = "dns"
      action     = "block"
      precedence = 40
      match = {
        domain_list_ids = ["00000000-0000-4000-8000-000000000001"]
      }
    },
    {
      # An application type rather than an application: 16 is Cloudflare's
      # "Do Not Inspect" type, so new members are bypassed without a change here.
      name       = "Do not inspect application types"
      type       = "http"
      action     = "off"
      precedence = 50
      match = {
        application_type_ids = [16]
      }
    },
    {
      # An internal domain answered by private DNS servers reached through a
      # tunnel or mesh, rather than by Gateway's public resolution.
      name       = "Resolve internal domain privately"
      type       = "resolver"
      action     = "resolve"
      precedence = 60
      match = {
        domains = ["corp.example"]
      }
      settings = {
        dns_resolvers = {
          ipv4 = [
            { ip = "10.0.0.53", route_through_private_network = true },
            { ip = "10.0.1.53", route_through_private_network = true },
          ]
        }
      }
    },
    {
      # Traffic to a provider that allow-lists source addresses leaves from the
      # account's dedicated egress IPs. Documentation ranges stand in for them.
      name       = "Egress via dedicated IPs to allow-listed provider"
      type       = "egress"
      action     = "egress"
      precedence = 70
      match = {
        destination_ip_cidrs = ["198.51.100.0/24"]
      }
      settings = {
        egress = {
          ipv4          = "203.0.113.10"
          ipv6          = "2001:db8:1:2::/64"
          ipv4_fallback = "203.0.113.20"
        }
      }
    },
    {
      # The catch-all Cloudflare advises before dedicated IPs are assigned:
      # everything else keeps the default shared egress addresses.
      name       = "Default egress for all other traffic"
      type       = "egress"
      action     = "egress"
      precedence = 80
      match = {
        protocols = ["tcp", "udp", "icmp"]
      }
    },
  ]

  # TLS decryption on, so the HTTP policy passes the uninspected-policy guard;
  # the managed CA is generated here rather than named by ID.
  settings = {
    tls_decrypt  = { enabled = true }
    activity_log = { enabled = true }
  }

  inspection_certificate = {}
}
