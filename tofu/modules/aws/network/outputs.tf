output "vpc_id" {
  description = "Identificador de la VPC creada en AWS"
  value       = aws_vpc.this.id
}

output "subnet_id" {
  description = "Identificador de la subred publica"
  value       = aws_subnet.public.id
}

output "security_group_id" {
  description = "Identificador del Security Group perimetral"
  value       = aws_security_group.edge.id
}

output "internet_gateway_id" {
  description = "Identificador del Internet Gateway adjunto a la VPC"
  value       = aws_internet_gateway.this.id
}
