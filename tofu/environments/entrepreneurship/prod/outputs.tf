output "server_public_ipv4" {
  description = "Direccion IPv4 publica estatica del servidor entrepreneurship en AWS Lightsail"
  value       = module.server.public_ipv4
}

output "server_public_ipv6" {
  description = "Direccion IPv6 publica del servidor entrepreneurship en AWS Lightsail"
  value       = module.server.public_ipv6
}

output "server_private_ipv4" {
  description = "Direccion IPv4 privada interna del servidor entrepreneurship"
  value       = module.server.private_ipv4
}

output "server_arn" {
  description = "ARN de la instancia Lightsail"
  value       = module.server.server_arn
}
