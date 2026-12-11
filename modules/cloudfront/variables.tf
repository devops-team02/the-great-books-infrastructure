variable "origins" {
  description = "CloudFront origins keyed by their unique origin IDs"
  type = map(object({
    domain_name = string
    origin_type = optional(string, "custom")
  }))
}

variable "default_origin_id" {
  description = "Origin ID used by the default cache behavior"
  type        = string
}

variable "ordered_cache_behaviors" {
  description = "Path-based cache behaviors that route requests to non-default origins"
  type = list(object({
    path_pattern     = string
    target_origin_id = string
  }))
  default = []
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

variable "aliases" {
  description = "Custom domain names (CNAMEs) for the CloudFront distribution"
  type        = list(string)
  default     = []
}

variable "acm_certificate_arn" {
  description = "ARN of the ACM certificate in us-east-1 (null uses default CloudFront cert)"
  type        = string
  default     = null
}

variable "origin_protocol_policy" {
  description = "Protocol policy for custom origins (http-only or https-only)"
  type        = string
  default     = "http-only"
}