variable "aws_region" {
  description = "Region de AWS para produccion corporativa"
  type        = string
  default     = "us-east-1"
}

variable "ssh_public_key" {
  description = "Llave SSH publica autorizada para produccion corporativa (usuario deploy)"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "instance_type" {
  description = "Tipo de instancia EC2 para produccion"
  type        = string
  default     = "t3.large" # 2 vCPU, 8 GB RAM
}

variable "architecture" {
  description = "Arquitectura de la AMI Debian 13 (amd64 o arm64)"
  type        = string
  default     = "amd64"
}

variable "root_volume_size_gb" {
  description = "Tamano del volumen raiz EBS gp3 cifrado en GB"
  type        = number
  default     = 80
}

variable "ssh_port" {
  description = "Puerto SSH permitido en el Security Group de AWS"
  type        = number
  default     = 22
}

variable "ssh_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para acceso SSH en produccion (obligatorio, ej. IP VPN/bastion)"
  type        = list(string)

  validation {
    condition     = length(var.ssh_allowed_cidrs) > 0
    error_message = "Debe especificar al menos un rango CIDR IPv4 autorizado para SSH en produccion."
  }
}

variable "enable_delete_protection" {
  description = "Habilitar proteccion contra terminacion accidental en EC2 (activo por defecto en prod)"
  type        = bool
  default     = true
}
