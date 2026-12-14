variable "compartment_ocid" {
  description = "OCID del compartimento en Oracle Cloud Infrastructure"
  type        = string
}

variable "network_name" {
  description = "Nombre descriptivo de la VCN en OCI"
  type        = string
}

variable "dns_label" {
  description = "Etiqueta DNS alfanumerica corta para la VCN (max 15 caracteres)"
  type        = string
  default     = "infravcn"
}

variable "vcn_cidr" {
  description = "Rango CIDR de la VCN"
  type        = string
  default     = "10.50.0.0/16"
}

variable "subnet_cidr" {
  description = "Rango CIDR de la subred publica"
  type        = string
  default     = "10.50.1.0/24"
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
  description = "Etiquetas freeform comunes para recursos de red en OCI"
  type        = map(string)
  default     = {}
}
