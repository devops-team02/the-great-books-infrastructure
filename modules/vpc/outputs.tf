output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.this.id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "Map of tier names to private subnet IDs"
  value       = { for k, v in aws_subnet.private : k => v.id }
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = aws_route_table.private.id
}