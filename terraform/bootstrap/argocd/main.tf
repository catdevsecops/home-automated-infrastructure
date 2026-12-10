resource "helm_release" "this" {
  name             = "argo-cd"
  repository       = "oci://ghcr.io/argoproj/argo-helm"
  chart            = "argo-cd"
  version          = "9.5.2"
  namespace        = "argo"
  create_namespace = true


  values = sensitive([
    yamlencode({
      global = {
        tolerations = [
          {
            key      = "node-role.kubernetes.io/control-plane"
            operator = "Exists"
            effect   = "NoSchedule"
          }
        ]
        nodeSelector = {
          "node-role.kubernetes.io/control-plane" = ""
        }
      },
      "redis-ha" = {
        enabled = false
      },
      redis = {
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled   = true
            namespace = "prometheus"
          }
        }
      },
      controller = {
        replicas = 1
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled   = true
            namespace = "prometheus"
          }
        }
      },
      server = {
        replicas  = 1
        extraArgs = ["--insecure"]
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled   = true
            namespace = "prometheus"
          }
        }
      },
      repoServer = {
        replicas = 1
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled   = true
            namespace = "prometheus"
          }
        }
      },
      notifications = {
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled   = true
            namespace = "prometheus"
          }
        }
      },
      applicationSet = {
        replicas = 1
      }
      configs = {
        repositories = {
          home = {
            url           = "git@github.com:catdevsecops/home-automated-infrastructure.git"
            sshPrivateKey = aws_ssm_parameter.argocd_private_key.value
          }
        }
        cm = {
          url = "https://argo.cavaleiro.in"
          "oidc.config" = yamlencode({
            name = "Google Workspace (Cognito)"
            # Dex resolves "issuer" itself via HTTP GET to fetch
            # .well-known/openid-configuration, so it can't go through the
            # $secretName:key indirection (that substitution only applies to
            # clientID/clientSecret). Not a secret anyway - read straight
            # from the cognito-auth stack's remote state.
            issuer = data.terraform_remote_state.cognito_auth.outputs.oidc_issuer
            # No secret name prefix: ArgoCD always resolves clientID/
            # clientSecret against its own argocd-secret, where the
            # ExternalSecret in terraform/us-east-2/ssm/argocd merges these
            # keys in. A "$name:key" prefix pointing anywhere else (e.g. the
            # old standalone "argocd-oidc" secret) is never consulted.
            clientID        = "$oidc.clientID"
            clientSecret    = "$oidc.clientSecret"
            requestedScopes = ["openid", "email", "profile"]
          })
        }
        rbac = {
          "policy.default" = "role:admin"
        }
      }
    })
  ])
}

resource "aws_ssm_parameter" "argocd_private_key" {
  name  = "/argocd/private_key"
  type  = "SecureString"
  value = "secret"
  lifecycle {
    ignore_changes = [
      value
    ]
  }
}
