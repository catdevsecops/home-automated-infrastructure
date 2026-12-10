variable "root_domain" {
  description = "Zona Cloudflare onde o domínio de autenticação será criado"
  type        = string
  default     = "cavaleiro.in"
}

variable "auth_domain" {
  description = "Domínio custom do Cognito Hosted UI (SAML/OIDC broker)"
  type        = string
  default     = "auth.cavaleiro.in"
}

variable "user_pool_name" {
  description = "Nome do Cognito User Pool"
  type        = string
  default     = "skynet-corp-auth"
}

variable "relying_party_callback_urls" {
  description = "Callback URLs das aplicações que vão autenticar via este User Pool (ex: Hermes dashboard)"
  type        = list(string)
  default     = ["https://hermes.cavaleiro.in/auth/callback"]
}

variable "relying_party_logout_urls" {
  description = "Logout URLs das aplicações que vão autenticar via este User Pool"
  type        = list(string)
  default     = ["https://hermes.cavaleiro.in"]
}

variable "argocd_callback_urls" {
  description = "Callback URLs do App Client do ArgoCD"
  type        = list(string)
  default     = ["https://argo.cavaleiro.in/auth/callback"]
}

variable "argocd_logout_urls" {
  description = "Logout URLs do App Client do ArgoCD"
  type        = list(string)
  default     = ["https://argo.cavaleiro.in"]
}

variable "grafana_callback_urls" {
  description = "Callback URLs do App Client do Grafana"
  type        = list(string)
  default     = ["https://grafana.cavaleiro.in/login/generic_oauth"]
}

variable "grafana_logout_urls" {
  description = "Logout URLs do App Client do Grafana"
  type        = list(string)
  default     = ["https://grafana.cavaleiro.in"]
}

variable "prometheus_callback_urls" {
  description = "Callback URLs do App Client do oauth2-proxy em frente ao Prometheus"
  type        = list(string)
  default     = ["https://prom.cavaleiro.in/oauth2/callback"]
}

variable "prometheus_logout_urls" {
  description = "Logout URLs do App Client do oauth2-proxy em frente ao Prometheus"
  type        = list(string)
  default     = ["https://prom.cavaleiro.in"]
}
