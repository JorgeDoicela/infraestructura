output "server_id" {
  description = "OCID unico de la instancia en OCI"
  value       = oci_core_instance.this.id
}

output "server_name" {
  description = "Nombre asignado a la instancia"
  value       = oci_core_instance.this.display_name
}

output "public_ipv4" {
  description = "Direccion IPv4 publica asignada a la instancia OCI"
  value       = oci_core_instance.this.public_ip
}

output "private_ipv4" {
  description = "Direccion IPv4 privada dentro de la VCN"
  value       = oci_core_instance.this.private_ip
}

output "status" {
  description = "Estado del ciclo de vida de la instancia OCI"
  value       = oci_core_instance.this.state
}
