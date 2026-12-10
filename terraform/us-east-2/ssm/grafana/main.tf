# Value is populated manually after apply from the us-east-2/cognito-auth
# stack outputs (grafana_client_id, grafana_client_secret, hosted_ui_domain);
# ignore_changes keeps subsequent plans from wiping it back to "secure".
# auth_url/token_url/api_url follow the Cognito Hosted UI's fixed OAuth2
# paths under hosted_ui_domain - Grafana's generic_oauth needs them
# explicit, unlike ArgoCD's OIDC which only needs the issuer.
resource "aws_ssm_parameter" "k8s_app_secret" {
  name        = "/k8s/grafana"
  description = "grafana oidc client (google workspace saml via cognito)"
  type        = "SecureString"

  value = jsonencode({
    oidc_client_id     = "secure"
    oidc_client_secret = "secure"
    oidc_auth_url      = "secure"
    oidc_token_url     = "secure"
    oidc_api_url       = "secure"
  })

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}

resource "kubernetes_manifest" "grafana_oidc_external_secret" {
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata = {
      name      = "grafana-oidc"
      namespace = "prometheus"
    }
    spec = {
      refreshInterval = "12h"
      secretStoreRef = {
        name = "aws-ssm-store"
        kind = "ClusterSecretStore"
      }
      target = {
        name           = "grafana-oidc"
        creationPolicy = "Owner"
      }
      data = [
        {
          secretKey = "clientId"
          remoteRef = { key = "/k8s/grafana", property = "oidc_client_id" }
        },
        {
          secretKey = "clientSecret"
          remoteRef = { key = "/k8s/grafana", property = "oidc_client_secret" }
        },
        {
          secretKey = "authUrl"
          remoteRef = { key = "/k8s/grafana", property = "oidc_auth_url" }
        },
        {
          secretKey = "tokenUrl"
          remoteRef = { key = "/k8s/grafana", property = "oidc_token_url" }
        },
        {
          secretKey = "apiUrl"
          remoteRef = { key = "/k8s/grafana", property = "oidc_api_url" }
        },
      ]
    }
  }
}
