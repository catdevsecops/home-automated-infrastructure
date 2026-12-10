# client_id/client_secret are populated manually after apply from the
# us-east-2/cognito-auth stack outputs (prometheus_client_id,
# prometheus_client_secret); ignore_changes keeps subsequent plans from
# wiping them back to "secure". cookie_secret is generated once by
# Terraform itself (oauth2-proxy needs a random 32-byte string, not a
# Cognito-issued value) and also left out of future plans so a `taint`
# elsewhere never silently rotates it and breaks live sessions.
resource "random_password" "cookie_secret" {
  length  = 32
  special = false
}

resource "aws_ssm_parameter" "k8s_app_secret" {
  name        = "/k8s/prometheus-oauth2-proxy"
  description = "oauth2-proxy oidc client fronting prometheus (google workspace saml via cognito)"
  type        = "SecureString"

  value = jsonencode({
    oidc_client_id     = "secure"
    oidc_client_secret = "secure"
    cookie_secret      = random_password.cookie_secret.result
  })

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}

resource "kubernetes_manifest" "prometheus_oauth2_proxy_external_secret" {
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata = {
      name      = "prometheus-oauth2-proxy"
      namespace = "prometheus"
    }
    spec = {
      refreshInterval = "12h"
      secretStoreRef = {
        name = "aws-ssm-store"
        kind = "ClusterSecretStore"
      }
      target = {
        name           = "prometheus-oauth2-proxy"
        creationPolicy = "Owner"
      }
      data = [
        {
          secretKey = "client-id"
          remoteRef = { key = "/k8s/prometheus-oauth2-proxy", property = "oidc_client_id" }
        },
        {
          secretKey = "client-secret"
          remoteRef = { key = "/k8s/prometheus-oauth2-proxy", property = "oidc_client_secret" }
        },
        {
          secretKey = "cookie-secret"
          remoteRef = { key = "/k8s/prometheus-oauth2-proxy", property = "cookie_secret" }
        },
      ]
    }
  }
}
