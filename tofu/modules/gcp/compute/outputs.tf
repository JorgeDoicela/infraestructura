output "server_id" {
  description = "Identificador unico de la instancia GCE"
  value       = google_compute_instance.this.instance_id
}

output "server_name" {
  description = "Nombre asignado a la instancia"
  value       = google_compute_instance.this.name
}

output "public_ipv4" {
  description = "Direccion IPv4 publica estatica reservada en GCP"
  value       = google_compute_address.this.address
}

output "private_ipv4" {
  description = "Direccion IPv4 privada dentro de la VPC"
  value       = google_compute_instance.this.network_interface[0].network_ip
}

output "status" {
  description = "Estado actual de la instancia"
  value       = google_compute_instance.this.current_status
}
