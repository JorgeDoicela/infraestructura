terraform {
  required_version = ">= 1.12.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0"
    }
  }
}

data "aws_ami" "debian_13" {
  most_recent = true
  owners      = ["136693071363"] # Debian Cloud Team oficial en AWS

  filter {
    name   = "name"
    values = ["debian-13-${var.architecture}-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

locals {
  cloud_init = <<-EOT
    #cloud-config
    users:
      - name: ${var.deploy_user}
        groups: [sudo]
        shell: /bin/bash
        sudo: ALL=(ALL) NOPASSWD:ALL
        lock_passwd: true
        ssh_authorized_keys:
          - ${var.ssh_public_key}
    package_update: false
    package_upgrade: false
  EOT
}

resource "aws_instance" "this" {
  ami                         = data.aws_ami.debian_13.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_name
  associate_public_ip_address = true
  disable_api_termination     = var.enable_delete_protection
  user_data                   = local.cloud_init

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 obligatorio
    http_put_response_hop_limit = var.imds_hop_limit
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    encrypted             = true
    delete_on_termination = !var.enable_delete_protection
  }

  tags = merge(var.tags, {
    Name        = var.server_name
    environment = var.environment
    managed_by  = "opentofu"
  })

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_eip" "this" {
  domain   = "vpc"
  instance = aws_instance.this.id

  tags = merge(var.tags, {
    Name        = "${var.server_name}-eip"
    environment = var.environment
    managed_by  = "opentofu"
  })
}
