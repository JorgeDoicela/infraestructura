terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0"
    }
  }
}

locals {
  has_ipv4           = var.ip_address_type != "ipv6"
  has_ipv6           = var.ip_address_type != "ipv4"
  attach_static_ipv4 = local.has_ipv4

  bootstrap_script = <<-EOT
    #!/usr/bin/env bash
    set -euo pipefail

    DEPLOY_USER="${var.deploy_user}"

    if ! id -u "$${DEPLOY_USER}" >/dev/null 2>&1; then
      useradd --create-home --shell /bin/bash --groups sudo "$${DEPLOY_USER}"
      passwd -l "$${DEPLOY_USER}"
    else
      usermod -aG sudo "$${DEPLOY_USER}"
    fi

    chmod 0750 "/home/$${DEPLOY_USER}"
    install -d -m 0700 -o "$${DEPLOY_USER}" -g "$${DEPLOY_USER}" "/home/$${DEPLOY_USER}/.ssh"
    cat <<'SSH_KEY_EOF' > "/home/$${DEPLOY_USER}/.ssh/authorized_keys"
    ${var.ssh_public_key}
    SSH_KEY_EOF
    chown "$${DEPLOY_USER}:$${DEPLOY_USER}" "/home/$${DEPLOY_USER}/.ssh/authorized_keys"
    chmod 0600 "/home/$${DEPLOY_USER}/.ssh/authorized_keys"

    SUDOERS_TMP="/etc/sudoers.d/.90-$${DEPLOY_USER}.tmp"
    printf '%s ALL=(ALL) NOPASSWD:ALL\n' "$${DEPLOY_USER}" > "$${SUDOERS_TMP}"
    chmod 0440 "$${SUDOERS_TMP}"
    if command -v visudo >/dev/null 2>&1; then
      visudo -cf "$${SUDOERS_TMP}"
    fi
    mv "$${SUDOERS_TMP}" "/etc/sudoers.d/90-$${DEPLOY_USER}"
  EOT
}

resource "aws_lightsail_key_pair" "this" {
  name       = "${var.server_name}-key"
  public_key = var.ssh_public_key

  tags = merge(var.tags, {
    Name        = "${var.server_name}-key"
    environment = var.environment
    managed_by  = "opentofu"
  })
}

resource "aws_lightsail_instance" "this" {
  name              = var.server_name
  availability_zone = var.availability_zone
  blueprint_id      = var.blueprint_id
  bundle_id         = var.bundle_id
  key_pair_name     = aws_lightsail_key_pair.this.name
  ip_address_type   = var.ip_address_type
  user_data         = local.bootstrap_script

  tags = merge(var.tags, {
    Name        = var.server_name
    environment = var.environment
    managed_by  = "opentofu"
  })

  lifecycle {
    ignore_changes = [user_data]
  }
}

resource "aws_lightsail_static_ip" "this" {
  count = local.attach_static_ipv4 ? 1 : 0
  name  = "${var.server_name}-static-ip"
}

resource "aws_lightsail_static_ip_attachment" "this" {
  count          = local.attach_static_ipv4 ? 1 : 0
  static_ip_name = aws_lightsail_static_ip.this[0].name
  instance_name  = aws_lightsail_instance.this.name
}

resource "aws_lightsail_instance_public_ports" "this" {
  instance_name = aws_lightsail_instance.this.name

  port_info {
    protocol   = "tcp"
    from_port  = var.ssh_port
    to_port    = var.ssh_port
    cidrs      = local.has_ipv4 ? var.ssh_allowed_cidrs : []
    ipv6_cidrs = local.has_ipv6 ? var.ssh_allowed_ipv6_cidrs : []
  }

  port_info {
    protocol   = "tcp"
    from_port  = 80
    to_port    = 80
    cidrs      = local.has_ipv4 ? var.web_allowed_cidrs : []
    ipv6_cidrs = local.has_ipv6 ? var.web_allowed_ipv6_cidrs : []
  }

  port_info {
    protocol   = "tcp"
    from_port  = 443
    to_port    = 443
    cidrs      = local.has_ipv4 ? var.web_allowed_cidrs : []
    ipv6_cidrs = local.has_ipv6 ? var.web_allowed_ipv6_cidrs : []
  }
}
