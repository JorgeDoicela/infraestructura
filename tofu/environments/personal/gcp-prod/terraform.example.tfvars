# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: gcloud auth application-default login

gcp_project_id           = "tu-proyecto-gcp"
gcp_region               = "us-central1"
gcp_zone                 = "us-central1-a"
ssh_public_key           = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal personal-gcp@infra"
machine_type             = "e2-small"
image                    = "debian-cloud/debian-13"
boot_disk_size_gb        = 30
ssh_port                 = 22
ssh_allowed_cidrs        = ["0.0.0.0/0"]
enable_delete_protection = false
