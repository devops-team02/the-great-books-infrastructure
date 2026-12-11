output "distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.this.id
}

output "domain_name" {
  description = "HTTPS domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.this.domain_name
}

output "distribution_arn" {
  value = aws_cloudfront_distribution.this.arn
}

output "hosted_zone_id" {
  description = "CloudFront Route 53 zone ID for alias records"
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}