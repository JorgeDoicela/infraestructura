# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: aws configure / AWS_PROFILE / OIDC en CI

aws_region          = "us-east-1"
ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal work-prod@infra"
instance_type       = "t3.large"
architecture        = "amd64"
root_volume_size_gb = 80
ssh_port            = 22

# Obligatorio en produccion: restringir a la IP corporativa, VPN o bastion (sin valor por defecto)
ssh_allowed_cidrs        = ["203.0.113.10/32"]
enable_delete_protection = true
