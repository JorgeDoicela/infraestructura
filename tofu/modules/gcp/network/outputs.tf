output "network_id" {
  description = "Identificador de la VPC en GCP"
  value       = google_compute_network.this.id
}

output "subnetwork_id" {
  description = "Identificador de la subred en GCP"
  value       = google_compute_subnetwork.this.id
}

output "edge_network_tag" {
  description = "Etiqueta de red asociada a las reglas de firewall"
  value       = var.edge_network_tag
}
