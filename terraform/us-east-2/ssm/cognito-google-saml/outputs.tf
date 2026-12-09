output "parameter_name" {
  description = "Nome do SSM parameter lido pelo stack us-east-2/cognito-auth"
  value       = aws_ssm_parameter.google_saml_metadata.name
}
