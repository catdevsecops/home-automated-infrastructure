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
    key          = "us-east-1/acm-cognito-auth.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }
}

# Cognito custom domains only accept ACM certificates issued in us-east-1,
# regardless of the region the rest of the infrastructure runs in.
provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Environment = "Production"
      ManagedBy   = "terraform"
      Project     = "home-automated-infrastructure"
    }
  }
}

# The Cloudflare token (/k8s/traefik) lives in us-east-2, where the rest of
# the infrastructure's SSM parameters live.
provider "aws" {
  alias  = "us_east_2"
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
