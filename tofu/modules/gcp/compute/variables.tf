variable "server_name" {
  description = "Nombre o hostname de la instancia en Google Compute Engine"
  type        = string
}

variable "machine_type" {
  description = "Tipo de maquina en GCP (ej. e2-small, e2-medium, t2a-standard-2)"
  type        = string
  default     = "e2-small"
}

variable "image" {
  description = "Familia de imagen base en GCP (por defecto Debian 13 oficial)"
  type        = string
  default     = "debian-cloud/debian-13"
}

variable "region" {
  description = "Region de GCP"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zona de GCP"
  type        = string
  default     = "us-central1-a"
}

variable "boot_disk_size_gb" {
  description = "Tamano del disco de arranque pd-balanced en GB"
  type        = number
  default     = 30
}

variable "subnetwork_id" {
  description = "Identificador de la subred de GCP"
  type        = string
}

variable "network_tags" {
  description = "Etiquetas de red para aplicar reglas de firewall"
  type        = list(string)
  default     = ["infra-edge"]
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
  description = "Usuario administrativo sin root"
  type        = string
  default     = "deploy"
}

variable "enable_delete_protection" {
  description = "Proteccion contra borrado accidental de la instancia en GCP"
  type        = bool
  default     = false
}

variable "environment" {
  description = "Ambiente (prod, staging)"
  type        = string
}

variable "labels" {
  description = "Etiquetas de auditoria en GCP"
  type        = map(string)
  default     = {}
}
