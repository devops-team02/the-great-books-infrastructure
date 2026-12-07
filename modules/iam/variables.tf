variable "role_name" {
  description = "Name of the IAM role and instance profile"
  type        = string
}

variable "policy_arns" {
  description = "List of IAM policy ARNs to attach to the role"
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "Map of inline IAM policy names to JSON policy documents"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Map of tags to assign to the IAM role"
  type        = map(string)
  default     = {}
}