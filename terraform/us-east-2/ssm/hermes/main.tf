resource "aws_ssm_parameter" "k8s_app_secret" {
  name        = "/k8s/hermes"
  description = "hermes agent secrets (anthropic api key, dashboard oidc client, api server key)"
  type        = "SecureString"

  value = jsonencode({
    anthropic_api_key  = "secure"
    oidc_issuer        = "secure"
    oidc_client_id     = "secure"
    oidc_client_secret = "secure"
    api_server_key     = "secure"
  })

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}
