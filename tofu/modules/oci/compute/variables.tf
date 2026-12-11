variable "compartment_ocid" {
  description = "OCID del compartimento en OCI"
  type        = string
}

variable "server_name" {
  description = "Nombre o hostname de la instancia en OCI"
  type        = string
}

variable "availability_domain" {
  description = "Availability Domain de OCI (si se deja vacio, usa el primero disponible)"
  type        = string
  default     = ""
}

variable "shape" {
  description = "Shape flexible de OCI (ej. VM.Standard.A1.Flex ARM o VM.Standard.E4.Flex x86)"
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "ocpus" {
  description = "Cantidad de OCPUs asignadas al shape flexible"
  type        = number
  default     = 2
}

variable "memory_in_gbs" {
  description = "Cantidad de memoria RAM en GB"
  type        = number
  default     = 12
}

variable "boot_volume_size_gb" {
  description = "Tamano del volumen de arranque en GB (minimo 50 GB en OCI)"
  type        = number
  default     = 50
}

variable "ubuntu_version" {
  description = "Version oficial de Canonical Ubuntu en OCI cuando no se indica custom_image_ocid"
  type        = string
  default     = "26.04"
}

variable "custom_image_ocid" {
  description = "OCID opcional de una imagen personalizada (ej. Debian 13 custom) en OCI"
  type        = string
  default     = ""
}

variable "subnet_id" {
  description = "OCID de la subred publica de OCI"
  type        = string
}

variable "nsg_ids" {
  description = "Lista de OCIDs de Network Security Groups aplicados a la VNIC"
  type        = list(string)
  default     = []
}

variable "ssh_public_key" {
  description = "Llave SSH publica asignada al usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "La llave SSH publica debe tener un formato OpenSSH valido."
  }
}

variable "deploy_user" {
  description = "Usuario administrativo sin root creado por cloud-init"
  type        = string
  default     = "deploy"
}

variable "environment" {
  description = "Ambiente (prod, staging)"
  type        = string
}

variable "tags" {
  description = "Etiquetas freeform de auditoria en OCI"
  type        = map(string)
  default     = {}
}
