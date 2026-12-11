output "vpc_id" {
  description = "ID of the dev VPC"
  value       = module.vpc.vpc_id
}

output "nginx_public_ip" {
  description = "Public IP address of the Nginx/NAT instance"
  value       = module.ec2_nginx.public_ip
}

output "app_private_ips" {
  description = "Private IP addresses of the application instances"
  value       = { for k, v in module.ec2_app : k => v.private_ip }
}

output "db_private_ip" {
  description = "Private IP address of the database instance"
  value       = module.ec2_db.private_ip
}

output "consul_private_ip" {
  description = "Private IP address of the Consul instance"
  value       = module.ec2_consul.private_ip
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = module.cloudfront.domain_name
}

output "ssm_files_bucket_name" {
  description = "Name of the S3 bucket for SSM file transfers"
  value       = module.ssm_files.bucket_name
}

output "ssm_files_bucket_arn" {
  description = "ARN of the S3 bucket for SSM file transfers"
  value       = module.ssm_files.bucket_arn
}

output "route53_name_servers" {
  description = "NS servers to configure in Namecheap"
  value       = aws_route53_zone.main.name_servers
}

output "https_url" {
  description = "HTTPS endpoint URL for the application via CloudFront"
  value       = "https://${var.domain_name}"
}