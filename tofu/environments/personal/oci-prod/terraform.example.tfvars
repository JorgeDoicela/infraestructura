# Copiar a terraform.tfvars (ignorado por Git)
# Autenticacion recomendada: ~/.oci/config o variables OCI_CLI_* / TF_VAR_*

oci_region          = "us-ashburn-1"
compartment_ocid    = "ocid1.compartment.oc1..reemplazar_con_tu_compartment_ocid"
ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReemplazarConLlaveReal personal-oci@infra"
shape               = "VM.Standard.A1.Flex"
ocpus               = 2
memory_in_gbs       = 12
boot_volume_size_gb = 50
ubuntu_version      = "26.04"
custom_image_ocid   = ""
ssh_port            = 22
ssh_allowed_cidrs   = ["0.0.0.0/0"]
