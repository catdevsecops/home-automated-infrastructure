# Google Workspace SAML app metadata XML (downloaded from the Workspace
# Admin Console after creating the custom SAML app). Dummy value: apply this
# stack alone first, fill with `aws ssm put-parameter --overwrite` once the
# SAML app exists, then apply us-east-2/cognito-auth, which reads this value
# to create the Cognito SAML identity provider.
#
# Kept in its own stack/apply on purpose: the Cognito identity provider
# validates the XML at creation time, so a combined apply would always fail
# on first run with the dummy value.
resource "aws_ssm_parameter" "google_saml_metadata" {
  name        = "/k8s/cognito-auth/google-saml-metadata"
  description = "Google Workspace SAML app metadata XML for the Cognito identity provider"
  type        = "SecureString"
  value       = "secure"

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}
