variable "network_name" {
  description = "Nombre de la VPC en Google Cloud"
  type        = string
}

variable "region" {
  description = "Region de GCP para la subred"
  type        = string
  default     = "us-central1"
}

variable "subnet_cidr" {
  description = "Rango CIDR de la subred en GCP"
  type        = string
  default     = "10.40.1.0/24"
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
  description = "Rangos CIDR autorizados para acceso SSH en GCP"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_allowed_cidrs" {
  description = "Rangos CIDR autorizados para trafico web (80/443); restringible a rangos de Cloudflare"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "edge_network_tag" {
  description = "Etiqueta de red de GCP aplicada a las instancias perimetrales"
  type        = string
  default     = "infra-edge"
}
