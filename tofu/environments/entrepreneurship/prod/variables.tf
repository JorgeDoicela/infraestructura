variable "aws_region" {
  description = "Region de AWS para el entorno entrepreneurship"
  type        = string
  default     = "us-east-1"
}

variable "availability_zone" {
  description = "Zona de disponibilidad de AWS Lightsail"
  type        = string
  default     = "us-east-1a"
}

variable "blueprint_id" {
  description = "Imagen de sistema operativo en Lightsail"
  type        = string
  default     = "debian_13"
}

variable "bundle_id" {
  description = "Plan de recursos Lightsail (small_3_0 = 2 GB RAM, 2 vCPU, 60 GB SSD, Dual-Stack)"
  type        = string
  default     = "small_3_0"
}

variable "ip_address_type" {
  description = "Modo IP de la instancia Lightsail (dualstack recomendado para compatibilidad con ghcr.io y SSH)"
  type        = string
  default     = "dualstack"
}

variable "ssh_public_key" {
  description = "Llave SSH publica para el usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "ssh_port" {
  description = "Puerto SSH permitido en el firewall de Lightsail"
  type        = number
  default     = 22
}

variable "ssh_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para acceso SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ssh_allowed_ipv6_cidrs" {
  description = "Rangos CIDR IPv6 autorizados para acceso SSH"
  type        = list(string)
  default     = ["::/0"]
}

variable "web_allowed_cidrs" {
  description = "Rangos CIDR IPv4 autorizados para trafico web (80/443); restringible a Cloudflare"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_allowed_ipv6_cidrs" {
  description = "Rangos CIDR IPv6 autorizados para trafico web (80/443); restringible a Cloudflare"
  type        = list(string)
  default     = ["::/0"]
}
