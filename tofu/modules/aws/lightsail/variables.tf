variable "server_name" {
  description = "Nombre unico de la instancia AWS Lightsail"
  type        = string
}

variable "availability_zone" {
  description = "Zona de disponibilidad de AWS Lightsail (ej. us-east-1a)"
  type        = string
  default     = "us-east-1a"
}

variable "blueprint_id" {
  description = "Imagen de sistema operativo en Lightsail (ej. debian_13)"
  type        = string
  default     = "debian_13"
}

variable "bundle_id" {
  description = "Plan de recursos Lightsail (ej. small_3_0 = 2 GB RAM, 2 vCPU, 60 GB SSD, Dual-Stack)"
  type        = string
  default     = "small_3_0"
}

variable "ip_address_type" {
  description = "Modo de direccionamiento IP en Lightsail (dualstack, ipv4 o ipv6)"
  type        = string
  default     = "dualstack"

  validation {
    condition     = contains(["dualstack", "ipv4", "ipv6"], var.ip_address_type)
    error_message = "ip_address_type debe ser dualstack, ipv4 o ipv6."
  }
}

variable "deploy_user" {
  description = "Usuario de sistema creado en el arranque para administracion con Ansible"
  type        = string
  default     = "deploy"
}

variable "ssh_public_key" {
  description = "Llave publica SSH autorizada para el usuario deploy"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "Debe proporcionar una llave publica SSH valida (ssh-ed25519, ssh-rsa o ecdsa)."
  }
}

variable "ssh_port" {
  description = "Puerto TCP permitido para acceso SSH en el firewall de Lightsail"
  type        = number
  default     = 22

  validation {
    condition     = var.ssh_port >= 1 && var.ssh_port <= 65535
    error_message = "El puerto SSH debe estar entre 1 y 65535."
  }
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
  description = "Rangos CIDR IPv4 autorizados para trafico web (80/443); restringible a rangos de Cloudflare"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_allowed_ipv6_cidrs" {
  description = "Rangos CIDR IPv6 autorizados para trafico web (80/443); restringible a rangos de Cloudflare"
  type        = list(string)
  default     = ["::/0"]
}

variable "environment" {
  description = "Etiqueta de entorno (prod, staging)"
  type        = string
}

variable "tags" {
  description = "Etiquetas adicionales aplicadas a los recursos Lightsail"
  type        = map(string)
  default     = {}
}
