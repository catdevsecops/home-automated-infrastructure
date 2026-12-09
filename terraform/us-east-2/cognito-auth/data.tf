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

data "aws_region" "current" {}

# Populated by the dedicated us-east-2/ssm/cognito-google-saml stack, applied
# and filled with the real XML before this stack runs.
data "aws_ssm_parameter" "google_saml_metadata" {
  name            = "/k8s/cognito-auth/google-saml-metadata"
  with_decryption = true
}

data "terraform_remote_state" "acm_cognito_auth" {
  backend = "s3"

  config = {
    bucket       = "catdevsecops-terraform-state"
    key          = "us-east-1/acm-cognito-auth.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }
}
