variable "oci_region" {
  description = "Region de Oracle Cloud Infrastructure (ej. us-ashburn-1, sa-saopaulo-1)"
  type        = string
  default     = "us-ashburn-1"
}

variable "compartment_ocid" {
  description = "OCID del compartimento de OCI"
  type        = string
}

variable "ssh_public_key" {
  description = "Llave SSH publica personal para el usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "shape" {
  description = "Shape de instancia en OCI (VM.Standard.A1.Flex ARM Always Free o VM.Standard.E4.Flex x86)"
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "ocpus" {
  description = "Cantidad de OCPUs"
  type        = number
  default     = 2
}

variable "memory_in_gbs" {
  description = "Cantidad de RAM en GB"
  type        = number
  default     = 12
}

variable "boot_volume_size_gb" {
  description = "Tamano del volumen de arranque en GB (minimo 50 en OCI)"
  type        = number
  default     = 50
}

variable "ubuntu_version" {
  description = "Version de Canonical Ubuntu oficial en OCI si no se usa custom_image_ocid"
  type        = string
  default     = "26.04"
}

variable "custom_image_ocid" {
  description = "OCID opcional de imagen custom (ej. Debian 13 importada a OCI)"
  type        = string
  default     = ""
}

variable "ssh_port" {
  description = "Puerto SSH permitido en el Network Security Group de OCI"
  type        = number
  default     = 22
}

variable "ssh_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para acceso SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
