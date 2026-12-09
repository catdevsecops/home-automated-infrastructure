resource "aws_acm_certificate" "auth_domain" {
  domain_name       = var.auth_domain
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "cloudflare_dns_record" "auth_domain_validation" {
  zone_id = data.cloudflare_zone.cavaleiro.id
  name    = trimsuffix(tolist(aws_acm_certificate.auth_domain.domain_validation_options)[0].resource_record_name, ".")
  type    = tolist(aws_acm_certificate.auth_domain.domain_validation_options)[0].resource_record_type
  content = trimsuffix(tolist(aws_acm_certificate.auth_domain.domain_validation_options)[0].resource_record_value, ".")
  ttl     = 60
  proxied = false
}

resource "aws_acm_certificate_validation" "auth_domain" {
  certificate_arn         = aws_acm_certificate.auth_domain.arn
  validation_record_fqdns = [cloudflare_dns_record.auth_domain_validation.name]
}
