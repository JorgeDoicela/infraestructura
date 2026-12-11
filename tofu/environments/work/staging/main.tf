terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0"
    }
  }

  # Backend S3 remoto corporativo con state locking nativo (OpenTofu >= 1.10)
  # backend "s3" {
  #   bucket       = "work-infra-tfstate"
  #   key          = "aws/staging/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_key_pair" "deploy" {
  key_name   = "work-staging-deploy-key"
  public_key = var.ssh_public_key

  tags = {
    context     = "work"
    environment = "staging"
  }
}

module "network" {
  source            = "../../../modules/aws/network"
  network_name      = "work-net-staging"
  vpc_cidr          = "10.20.0.0/16"
  subnet_cidr       = "10.20.1.0/24"
  ssh_port          = var.ssh_port
  ssh_allowed_cidrs = var.ssh_allowed_cidrs

  tags = {
    context     = "work"
    environment = "staging"
  }
}

module "server" {
  source                   = "../../../modules/aws/compute"
  server_name              = "work-srv-staging-01"
  instance_type            = var.instance_type
  architecture             = var.architecture
  root_volume_size_gb      = var.root_volume_size_gb
  key_name                 = aws_key_pair.deploy.key_name
  ssh_public_key           = var.ssh_public_key
  subnet_id                = module.network.subnet_id
  security_group_ids       = [module.network.security_group_id]
  enable_delete_protection = var.enable_delete_protection
  environment              = "staging"

  tags = {
    context     = "work"
    environment = "staging"
  }

  depends_on = [module.network]
}
