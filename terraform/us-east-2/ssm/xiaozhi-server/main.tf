resource "aws_ssm_parameter" "k8s_app_secret" {
  name        = "/k8s/xiaozhi-server"
  description = "xiaozhi-esp32-server secrets (mysql root password)"
  type        = "SecureString"

  # Placeholder: o valor real e definido manualmente no SSM apos o apply
  # (ignore_changes abaixo impede o Terraform de sobrescrever a senha real).
  value = jsonencode({
    mysql_root_password = "secure"
  })

  lifecycle {
    ignore_changes = [
      value,
    ]
  }
}
