output "server_id" {
  description = "Identificador unico de la instancia EC2"
  value       = aws_instance.this.id
}

output "server_name" {
  description = "Nombre asignado a la instancia"
  value       = var.server_name
}

output "public_ipv4" {
  description = "Direccion IPv4 publica elastica (EIP) fija de la instancia EC2"
  value       = aws_eip.this.public_ip
}

output "private_ipv4" {
  description = "Direccion IPv4 privada dentro de la VPC"
  value       = aws_instance.this.private_ip
}

output "status" {
  description = "Estado actual de ejecucion de la instancia"
  value       = aws_instance.this.instance_state
}
