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
