terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.41.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5"
    }
  }
  required_version = ">= 1.14"

  backend "s3" {
    bucket       = "catdevsecops-terraform-state"
    key          = "us-east-2/cognito-auth.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = "us-east-2"
  default_tags {
    tags = {
      Environment = "Production"
      ManagedBy   = "terraform"
      Project     = "home-automated-infrastructure"
    }
  }
}

provider "cloudflare" {
  api_token = jsondecode(data.aws_ssm_parameter.cloudflare_token.value).token
}
