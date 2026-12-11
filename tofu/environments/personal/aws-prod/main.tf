terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0"
    }
  }

  # Backend S3 remoto personal con state locking nativo
  # backend "s3" {
  #   bucket       = "personal-infra-tfstate"
  #   key          = "aws/prod/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_key_pair" "deploy" {
  key_name   = "personal-aws-prod-deploy-key"
  public_key = var.ssh_public_key

  tags = {
    context     = "personal"
    environment = "prod"
  }
}

module "network" {
  source            = "../../../modules/aws/network"
  network_name      = "personal-net-aws-prod"
  vpc_cidr          = "10.10.0.0/16"
  subnet_cidr       = "10.10.1.0/24"
  ssh_port          = var.ssh_port
  ssh_allowed_cidrs = var.ssh_allowed_cidrs

  tags = {
    context     = "personal"
    environment = "prod"
  }
}

module "server" {
  source                   = "../../../modules/aws/compute"
  server_name              = "personal-aws-prod-01"
  instance_type            = var.instance_type
  architecture             = var.architecture
  root_volume_size_gb      = var.root_volume_size_gb
  key_name                 = aws_key_pair.deploy.key_name
  ssh_public_key           = var.ssh_public_key
  subnet_id                = module.network.subnet_id
  security_group_ids       = [module.network.security_group_id]
  enable_delete_protection = var.enable_delete_protection
  environment              = "prod"

  tags = {
    context     = "personal"
    environment = "prod"
  }

  depends_on = [module.network]
}
