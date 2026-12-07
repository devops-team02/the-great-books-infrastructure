output "distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.this.id
}

output "domain_name" {
  description = "HTTPS domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.this.domain_name
}

output "origin_access_identity_iam_arn" {
  description = "IAM ARN of the CloudFront Origin Access Identity (if created)"
  value       = try(aws_cloudfront_origin_access_identity.this[0].iam_arn, null)
}