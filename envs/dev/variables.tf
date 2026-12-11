variable "region" {
  description = "The region where the resources will be deployed"
  type        = string
  default     = "eu-north-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for subnets"
  type        = string
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
}

variable "private_subnet_cidrs" {
  description = "Map of tier names to private subnet CIDRs"
  type        = map(string)
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "domain_name" {
  description = "Custom domain name for the application"
  type        = string
}

variable "origin_protocol_policy" {
  description = "Protocol policy between CloudFront and Nginx (http-only or https-only)"
  type        = string
  default     = "http-only"
}