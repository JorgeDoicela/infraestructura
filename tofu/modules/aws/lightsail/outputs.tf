output "server_id" {
  description = "Identificador unico de la instancia Lightsail"
  value       = aws_lightsail_instance.this.id
}

output "server_arn" {
  description = "ARN de la instancia Lightsail"
  value       = aws_lightsail_instance.this.arn
}

output "server_name" {
  description = "Nombre asignado a la instancia Lightsail"
  value       = aws_lightsail_instance.this.name
}

output "public_ipv4" {
  description = "Direccion IPv4 publica estatica asignada a la instancia"
  value       = local.attach_static_ipv4 ? aws_lightsail_static_ip.this[0].ip_address : ""
}

output "public_ipv6" {
  description = "Direccion IPv6 publica asignada a la instancia"
  value       = try(aws_lightsail_instance.this.ipv6_addresses[0], "")
}

output "private_ipv4" {
  description = "Direccion IPv4 privada interna de la instancia Lightsail"
  value       = aws_lightsail_instance.this.private_ip_address
}
