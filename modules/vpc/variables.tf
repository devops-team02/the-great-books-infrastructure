variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for the subnets"
  type        = string
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
}

variable "private_subnet_cidrs" {
  description = "Map of tier names to CIDR blocks for private subnets"
  type        = map(string)
}

variable "tags" {
  description = "Map of tags to assign to VPC resources"
  type        = map(string)
  default     = {}
}