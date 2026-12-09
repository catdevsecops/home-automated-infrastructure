# Reuses the Cloudflare API token already stored for Traefik's DNS-01
# challenge (/k8s/traefik), instead of provisioning a second token.
data "aws_ssm_parameter" "cloudflare_token" {
  name            = "/k8s/traefik"
  with_decryption = true
}

data "cloudflare_zone" "cavaleiro" {
  filter = {
    name = var.root_domain
  }
}
