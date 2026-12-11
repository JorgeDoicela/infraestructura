output "vcn_id" {
  description = "OCID de la VCN creada en OCI"
  value       = oci_core_vcn.this.id
}

output "subnet_id" {
  description = "OCID de la subred publica en OCI"
  value       = oci_core_subnet.public.id
}

output "nsg_id" {
  description = "OCID del Network Security Group perimetral en OCI"
  value       = oci_core_network_security_group.edge.id
}
