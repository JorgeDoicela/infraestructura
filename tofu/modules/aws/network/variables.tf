variable "network_name" {
  description = "Nombre base de la VPC y recursos de red en AWS"
  type        = string
}

variable "vpc_cidr" {
  description = "Rango CIDR de la VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "Rango CIDR de la subred publica"
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Zona de disponibilidad de AWS para la subred (opcional)"
  type        = string
  default     = null
}

variable "ssh_port" {
  description = "Puerto TCP permitido para administracion SSH"
  type        = number
  default     = 22

  validation {
    condition     = var.ssh_port >= 1 && var.ssh_port <= 65535
    error_message = "El puerto SSH debe estar entre 1 y 65535."
  }
}

variable "ssh_allowed_cidrs" {
  description = "Lista de rangos CIDR IPv4 autorizados para SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_allowed_cidrs" {
  description = "Lista de rangos CIDR IPv4 autorizados para trafico web (80/443); restringible a rangos de Cloudflare"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "tags" {
  description = "Etiquetas comunes para los recursos de red en AWS"
  type        = map(string)
  default     = {}
}
