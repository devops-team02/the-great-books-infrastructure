variable "bucket_name" {
  type        = string
  default     = ""
  description = "The name of the S3 bucket"
}

variable "acl" {
  type        = string
  default     = "private"
  description = "The ACL of the S3 bucket"
}

variable "versioning" {
  type        = bool
  default     = false
  description = "The versioning status of the S3 bucket"
}

variable "sse_algorithm" {
  type        = string
  default     = "AES256"
  description = "The server-side encryption algorithm for the S3 bucket"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "A map of tags to assign to the resource"
}

variable "cloudfront_oai_iam_arn" {
  type        = string
  default     = null
  description = "IAM ARN of the CloudFront Origin Access Identity allowed to read objects"
}