variable "server_name" {
  description = "Nombre o hostname de la instancia EC2"
  type        = string
}

variable "instance_type" {
  description = "Tipo de instancia EC2 (ej. t3.small, t3.medium, t4g.small)"
  type        = string
  default     = "t3.small"
}

variable "architecture" {
  description = "Arquitectura de la AMI Debian 13 (amd64 o arm64)"
  type        = string
  default     = "amd64"

  validation {
    condition     = contains(["amd64", "arm64"], var.architecture)
    error_message = "La arquitectura debe ser amd64 o arm64."
  }
}

variable "root_volume_size_gb" {
  description = "Tamano del volumen raiz EBS gp3 cifrado en GB"
  type        = number
  default     = 30
}

variable "key_name" {
  description = "Nombre del aws_key_pair registrado en la region"
  type        = string
}

variable "ssh_public_key" {
  description = "Llave SSH publica inyectada al usuario deploy via cloud-init"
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

variable "subnet_id" {
  description = "Identificador de la subred publica de AWS"
  type        = string
}

variable "security_group_ids" {
  description = "Lista de Security Groups asociados a la instancia"
  type        = list(string)
}

variable "enable_delete_protection" {
  description = "Habilita proteccion contra terminacion accidental en EC2"
  type        = bool
  default     = false
}

variable "imds_hop_limit" {
  description = "Limite de saltos HTTP para IMDSv2 (1 aisla contenedores Docker del metadata service)"
  type        = number
  default     = 1

  validation {
    condition     = var.imds_hop_limit >= 1 && var.imds_hop_limit <= 64
    error_message = "El limite de saltos IMDSv2 debe estar entre 1 y 64."
  }
}

variable "environment" {
  description = "Ambiente (prod, staging)"
  type        = string
}

variable "tags" {
  description = "Etiquetas adicionales de auditoria"
  type        = map(string)
  default     = {}
}
