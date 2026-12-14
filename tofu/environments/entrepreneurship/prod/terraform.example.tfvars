# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: aws configure --profile entrepreneurship (con usuario IAM, no root)

aws_region             = "us-east-1"
availability_zone      = "us-east-1a"
blueprint_id           = "debian_13"
bundle_id              = "small_3_0"
ip_address_type        = "dualstack"
ssh_public_key         = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal entrepreneurship@doicela.dev"
ssh_port               = 22
ssh_allowed_cidrs      = ["0.0.0.0/0"]
ssh_allowed_ipv6_cidrs = ["::/0"]
web_allowed_cidrs      = ["0.0.0.0/0"]
web_allowed_ipv6_cidrs = ["::/0"]
