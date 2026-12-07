variable "origin_domain_name" {
  description = "DNS domain name of the origin server (e.g., EC2 public DNS)"
  type        = string
}

variable "origin_id" {
  description = "Unique identifier for the CloudFront origin"
  type        = string
  default     = "nginx-origin"
}

variable "comment" {
  description = "Description comment for the CloudFront distribution"
  type        = string
  default     = "Managed by Terraform"
}

variable "tags" {
  description = "Map of tags to assign to the CloudFront distribution"
  type        = map(string)
  default     = {}
}