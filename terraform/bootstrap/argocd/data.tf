data "terraform_remote_state" "cognito_auth" {
  backend = "s3"

  config = {
    bucket       = "catdevsecops-terraform-state"
    key          = "us-east-2/cognito-auth.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }
}
