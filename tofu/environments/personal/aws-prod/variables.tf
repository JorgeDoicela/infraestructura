variable "aws_region" {
  description = "Region de AWS para proyectos personales"
  type        = string
  default     = "us-east-1"
}

variable "ssh_public_key" {
  description = "Llave SSH publica personal para el usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "instance_type" {
  description = "Tipo de instancia EC2 (ej. t4g.small ARM64 o t3.small x86_64)"
  type        = string
  default     = "t4g.small"
}

variable "architecture" {
  description = "Arquitectura de la AMI Debian 13 (arm64 para t4g.* o amd64 para t3.*)"
  type        = string
  default     = "arm64"
}

variable "root_volume_size_gb" {
  description = "Tamano del volumen raiz EBS gp3 cifrado en GB"
  type        = number
  default     = 30
}

variable "ssh_port" {
  description = "Puerto SSH permitido en el Security Group de AWS"
  type        = number
  default     = 22
}

variable "ssh_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para acceso SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_delete_protection" {
  description = "Habilitar proteccion contra terminacion accidental"
  type        = bool
  default     = false
}
