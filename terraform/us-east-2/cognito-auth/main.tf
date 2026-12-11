# ---------------------------------------------------------------------------
# Cognito User Pool - brokers Google Workspace SAML into OIDC for apps that
# only speak OIDC (e.g. Hermes dashboard).
# ---------------------------------------------------------------------------
resource "aws_cognito_user_pool" "corp_auth" {
  name             = var.user_pool_name
  alias_attributes = ["email"]

  schema {
    name                = "email"
    attribute_data_type = "String"
    required            = true
    # Must be mutable for any attribute sourced from a SAML IdP.
    mutable = true

    string_attribute_constraints {
      min_length = 0
      max_length = 2048
    }
  }
}

# Cognito validates, only at domain-creation time, that the custom domain's
# parent zone has a resolvable A record - it refuses apex zones with no A
# record at all, even though the actual traffic goes through the CNAME
# below, not this one. Safe to remove after aws_cognito_user_pool_domain
# below is created successfully; left in place so a future recreate of the
# domain (e.g. tainted resource) doesn't hit the same validation error.
resource "cloudflare_dns_record" "root_domain_dummy_a" {
  zone_id = data.cloudflare_zone.cavaleiro.id
  name    = var.root_domain
  type    = "A"
  content = "192.0.2.1" # TEST-NET-1 (RFC 5737); never meant to be reachable.
  ttl     = 1           # Required by Cloudflare when proxied = true (TTL is auto-managed).
  proxied = true
}

resource "aws_cognito_user_pool_domain" "corp_auth" {
  domain          = var.auth_domain
  user_pool_id    = aws_cognito_user_pool.corp_auth.id
  certificate_arn = data.terraform_remote_state.acm_cognito_auth.outputs.certificate_arn

  depends_on = [cloudflare_dns_record.root_domain_dummy_a]
}

resource "cloudflare_dns_record" "auth_domain_cname" {
  zone_id = data.cloudflare_zone.cavaleiro.id
  name    = var.auth_domain
  type    = "CNAME"
  content = aws_cognito_user_pool_domain.corp_auth.cloudfront_distribution
  ttl     = 300
  # AWS's own CloudFront distribution must terminate TLS directly;
  # proxying it through Cloudflare breaks the Cognito Hosted UI.
  proxied = false
}

resource "aws_cognito_identity_provider" "google_workspace" {
  user_pool_id  = aws_cognito_user_pool.corp_auth.id
  provider_name = "GoogleWorkspace"
  provider_type = "SAML"

  provider_details = {
    MetadataFile = data.aws_ssm_parameter.google_saml_metadata.value
  }

  attribute_mapping = {
    email = "email"
  }

  lifecycle {
    ignore_changes = [
      # Computed by AWS from MetadataFile; without ignoring it, every plan
      # shows a spurious diff. See hashicorp/terraform-provider-aws#4831.
      provider_details["ActiveEncryptionCertificate"],
    ]
  }
}

resource "aws_cognito_user_pool_client" "hermes" {
  name            = "hermes"
  user_pool_id    = aws_cognito_user_pool.corp_auth.id
  generate_secret = true

  supported_identity_providers = [aws_cognito_identity_provider.google_workspace.provider_name]

  callback_urls = var.relying_party_callback_urls
  logout_urls   = var.relying_party_logout_urls

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["openid", "email", "profile"]
}

resource "aws_cognito_user_pool_client" "argocd" {
  name            = "argocd"
  user_pool_id    = aws_cognito_user_pool.corp_auth.id
  generate_secret = true

  supported_identity_providers = [aws_cognito_identity_provider.google_workspace.provider_name]

  callback_urls = var.argocd_callback_urls
  logout_urls   = var.argocd_logout_urls

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["openid", "email", "profile"]
}

resource "aws_cognito_user_pool_client" "grafana" {
  name            = "grafana"
  user_pool_id    = aws_cognito_user_pool.corp_auth.id
  generate_secret = true

  supported_identity_providers = [aws_cognito_identity_provider.google_workspace.provider_name]

  callback_urls = var.grafana_callback_urls
  logout_urls   = var.grafana_logout_urls

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["openid", "email", "profile"]
}

# Fronting Prometheus itself, which has no native auth - oauth2-proxy sits
# in front of it as a Traefik ForwardAuth target.
resource "aws_cognito_user_pool_client" "prometheus" {
  name            = "prometheus"
  user_pool_id    = aws_cognito_user_pool.corp_auth.id
  generate_secret = true

  supported_identity_providers = [aws_cognito_identity_provider.google_workspace.provider_name]

  callback_urls = var.prometheus_callback_urls
  logout_urls   = var.prometheus_logout_urls

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["openid", "email", "profile"]
}
