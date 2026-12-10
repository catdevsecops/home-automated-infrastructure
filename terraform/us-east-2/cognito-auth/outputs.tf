output "oidc_issuer" {
  description = "OIDC issuer URL que o Hermes (ou outro app) deve usar como HERMES_DASHBOARD_OIDC_ISSUER"
  value       = "https://cognito-idp.${data.aws_region.current.region}.amazonaws.com/${aws_cognito_user_pool.corp_auth.id}"
}

output "hosted_ui_domain" {
  description = "Domínio do Cognito Hosted UI"
  value       = "https://${var.auth_domain}"
}

output "hermes_client_id" {
  description = "Client ID do App Client criado para o Hermes"
  value       = aws_cognito_user_pool_client.hermes.id
}

output "hermes_client_secret" {
  description = "Client secret do App Client criado para o Hermes"
  value       = aws_cognito_user_pool_client.hermes.client_secret
  sensitive   = true
}

output "argocd_client_id" {
  description = "Client ID do App Client criado para o ArgoCD"
  value       = aws_cognito_user_pool_client.argocd.id
}

output "argocd_client_secret" {
  description = "Client secret do App Client criado para o ArgoCD"
  value       = aws_cognito_user_pool_client.argocd.client_secret
  sensitive   = true
}

output "grafana_client_id" {
  description = "Client ID do App Client criado para o Grafana"
  value       = aws_cognito_user_pool_client.grafana.id
}

output "grafana_client_secret" {
  description = "Client secret do App Client criado para o Grafana"
  value       = aws_cognito_user_pool_client.grafana.client_secret
  sensitive   = true
}

output "prometheus_client_id" {
  description = "Client ID do App Client criado para o oauth2-proxy (Prometheus)"
  value       = aws_cognito_user_pool_client.prometheus.id
}

output "prometheus_client_secret" {
  description = "Client secret do App Client criado para o oauth2-proxy (Prometheus)"
  value       = aws_cognito_user_pool_client.prometheus.client_secret
  sensitive   = true
}
