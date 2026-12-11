# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: aws configure / AWS_PROFILE / OIDC en CI

aws_region          = "us-east-1"
ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal work-staging@infra"
instance_type       = "t3.medium"
architecture        = "amd64"
root_volume_size_gb = 40
ssh_port            = 22

# Recomendado: restringir a la IP corporativa o VPN (ej. ["203.0.113.10/32"])
ssh_allowed_cidrs        = ["0.0.0.0/0"]
enable_delete_protection = false
