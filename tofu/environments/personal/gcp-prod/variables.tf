variable "gcp_project_id" {
  description = "ID del proyecto en Google Cloud"
  type        = string
}

variable "gcp_region" {
  description = "Region de Google Cloud"
  type        = string
  default     = "us-central1"
}

variable "gcp_zone" {
  description = "Zona de Google Cloud"
  type        = string
  default     = "us-central1-a"
}

variable "ssh_public_key" {
  description = "Llave SSH publica personal para el usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "machine_type" {
  description = "Tipo de maquina GCE (ej. e2-small, e2-medium)"
  type        = string
  default     = "e2-small"
}

variable "image" {
  description = "Familia de imagen base en GCP"
  type        = string
  default     = "debian-cloud/debian-13"
}

variable "boot_disk_size_gb" {
  description = "Tamano del disco de arranque en GB"
  type        = number
  default     = 30
}

variable "ssh_port" {
  description = "Puerto SSH permitido en el firewall de GCP"
  type        = number
  default     = 22
}

variable "ssh_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para acceso SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_delete_protection" {
  description = "Habilitar proteccion contra borrado accidental"
  type        = bool
  default     = false
}
