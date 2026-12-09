output "certificate_arn" {
  description = "ARN do certificado validado para auth.cavaleiro.in, consumido pelo stack us-east-2/cognito-auth"
  value       = aws_acm_certificate_validation.auth_domain.certificate_arn
}
