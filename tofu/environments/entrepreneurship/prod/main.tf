terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0"
    }
  }

  # Backend S3 remoto con cifrado y state locking nativo (crear el bucket antes de tofu init)
  backend "s3" {
    bucket       = "jorgedoicela-entrepreneurship-tfstate"
    key          = "aws/prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region
}

module "server" {
  source                 = "../../../modules/aws/lightsail"
  server_name            = "entrepreneurship-aws-prod-01"
  availability_zone      = var.availability_zone
  blueprint_id           = var.blueprint_id
  bundle_id              = var.bundle_id
  ip_address_type        = var.ip_address_type
  deploy_user            = "admin"
  ssh_public_key         = var.ssh_public_key
  ssh_port               = var.ssh_port
  ssh_allowed_cidrs      = var.ssh_allowed_cidrs
  ssh_allowed_ipv6_cidrs = var.ssh_allowed_ipv6_cidrs
  web_allowed_cidrs      = var.web_allowed_cidrs
  web_allowed_ipv6_cidrs = var.web_allowed_ipv6_cidrs
  environment            = "prod"

  tags = {
    context     = "entrepreneurship"
    environment = "prod"
    domain      = "doicela.dev"
  }
}
