# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: aws configure / AWS_PROFILE

aws_region               = "us-east-1"
ssh_public_key           = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal personal-aws@infra"
instance_type            = "t4g.small"
architecture             = "arm64"
root_volume_size_gb      = 30
ssh_port                 = 22
ssh_allowed_cidrs        = ["0.0.0.0/0"]
enable_delete_protection = false
