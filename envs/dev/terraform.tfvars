environment        = "dev"
region             = "eu-north-1"
vpc_cidr           = "10.0.0.0/16"
availability_zone  = "eu-north-1a"
public_subnet_cidr = "10.0.10.0/24"
private_subnet_cidrs = {
  app    = "10.0.1.0/24"
  db     = "10.0.2.0/24"
  consul = "10.0.3.0/24"
}
instance_type = "t3.small"
domain_name            = "the-great-books.me"
origin_protocol_policy = "http-only"