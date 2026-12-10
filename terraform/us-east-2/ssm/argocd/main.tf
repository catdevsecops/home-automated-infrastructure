# Value is populated manually after apply from the us-east-2/cognito-auth
# stack outputs (argocd_client_id, argocd_client_secret) + oidc_issuer;
# ignore_changes keeps subsequent plans from wiping it back to "secure".
resource "aws_ssm_parameter" "k8s_app_secret" {
  name        = "/k8s/argocd"
  description = "argocd oidc client (google workspace saml via cognito)"
  type        = "SecureString"

  value = jsonencode({
    oidc_issuer        = "secure"
    oidc_client_id     = "secure"
    oidc_client_secret = "secure"
  })

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}

# The "$secretName:key" substitution ArgoCD performs on oidc.config fields
# is only honored against its own "argocd-secret" (the one argo-helm itself
# manages via configs.secret.extra) - a standalone secret with a matching
# name/key is never consulted. Target must be "argocd-secret" with
# creationPolicy Merge so this only adds keys without fighting Helm for
# ownership of the resource.
resource "kubernetes_manifest" "argocd_oidc_external_secret" {
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata = {
      name      = "argocd-oidc"
      namespace = "argo"
    }
    spec = {
      refreshInterval = "12h"
      secretStoreRef = {
        name = "aws-ssm-store"
        kind = "ClusterSecretStore"
      }
      target = {
        name           = "argocd-secret"
        creationPolicy = "Merge"
      }
      data = [
        {
          secretKey = "oidc.clientID"
          remoteRef = { key = "/k8s/argocd", property = "oidc_client_id" }
        },
        {
          secretKey = "oidc.clientSecret"
          remoteRef = { key = "/k8s/argocd", property = "oidc_client_secret" }
        },
      ]
    }
  }
}
