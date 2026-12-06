terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr             = var.vpc_cidr
  availability_zone    = var.availability_zone
  public_subnet_cidr   = var.public_subnet_cidr
  private_subnet_cidrs = var.private_subnet_cidrs

  tags = {
    Name = "${var.environment}-vpc"
  }
}

module "sg_nginx" {
  source = "../../modules/security_group"

  vpc_id      = module.vpc.vpc_id
  name        = "${var.environment}-nginx-nat-sg"
  description = "Security group for Nginx reverse proxy and NAT instance"

  ingress_rules = [
    {
      description = "HTTP from internet"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "HTTPS from internet"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "Outbound NAT traffic from private subnets"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = values(var.private_subnet_cidrs)
    }
  ]

  tags = {
    Name = "${var.environment}-nginx-nat-sg"
  }
}

module "sg_app" {
  source = "../../modules/security_group"

  vpc_id      = module.vpc.vpc_id
  name        = "${var.environment}-app-sg"
  description = "Security group for application servers"

  ingress_rules = [
    {
      description     = "App traffic from Nginx proxy"
      from_port       = 8080
      to_port         = 8080
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id]
    }
  ]

  tags = {
    Name = "${var.environment}-app-sg"
  }
}

module "sg_db" {
  source = "../../modules/security_group"

  vpc_id      = module.vpc.vpc_id
  name        = "${var.environment}-db-sg"
  description = "Security group for database server"

  ingress_rules = [
    {
      description     = "PostgreSQL from application servers"
      from_port       = 5432
      to_port         = 5432
      protocol        = "tcp"
      security_groups = [module.sg_app.security_group_id]
    }
  ]

  tags = {
    Name = "${var.environment}-db-sg"
  }
}

module "sg_consul" {
  source = "../../modules/security_group"

  vpc_id      = module.vpc.vpc_id
  name        = "${var.environment}-consul-sg"
  description = "Security group for Consul server"

  ingress_rules = [
    {
      description     = "Consul HTTP API and DNS from internal tiers"
      from_port       = 8500
      to_port         = 8600
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    },
    {
      description     = "Consul Serf LAN TCP from internal tiers"
      from_port       = 8301
      to_port         = 8301
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    },
    {
      description     = "Consul Serf LAN UDP from internal tiers"
      from_port       = 8301
      to_port         = 8301
      protocol        = "udp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    }
  ]

  tags = {
    Name = "${var.environment}-consul-sg"
  }
}

module "iam_ec2" {
  source = "../../modules/iam"

  role_name = "${var.environment}-ec2-ssm-role"
  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  ]

  inline_policies = {
    s3_avatars_put = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Effect   = "Allow"
          Action   = ["s3:PutObject"]
          Resource = "${module.s3.bucket_arn}/avatars/*"
        }
      ]
    })
  }

  tags = {
    Name = "${var.environment}-ec2-ssm-role"
  }
}

module "ec2_nginx" {
  source = "../../modules/ec2"

  ami_id                      = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = module.vpc.public_subnet_id
  vpc_security_group_ids      = [module.sg_nginx.security_group_id]
  iam_instance_profile        = module.iam_ec2.instance_profile_name
  associate_public_ip_address = true
  source_dest_check           = false

  tags = {
    Name = "${var.environment}-nginx-nat"
    Role = "nginx-nat"
  }
}

module "ec2_app" {
  for_each = toset(["1", "2"])
  source   = "../../modules/ec2"

  ami_id                 = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["app"]
  vpc_security_group_ids = [module.sg_app.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name

  tags = {
    Name = "${var.environment}-app-${each.key}"
    Role = "app"
  }
}

module "ec2_db" {
  source = "../../modules/ec2"

  ami_id                 = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["db"]
  vpc_security_group_ids = [module.sg_db.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name

  tags = {
    Name = "${var.environment}-db"
    Role = "db"
  }
}

module "ec2_consul" {
  source = "../../modules/ec2"

  ami_id                 = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["consul"]
  vpc_security_group_ids = [module.sg_consul.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name

  tags = {
    Name = "${var.environment}-consul"
    Role = "consul"
  }
}

module "cloudfront" {
  source = "../../modules/cloudfront"

  origins = {
    "${var.environment}-nginx-origin" = {
      domain_name = module.ec2_nginx.public_dns
      origin_type = "custom"
    }
    "${var.environment}-s3-origin" = {
      domain_name = module.s3.bucket_regional_domain_name
      origin_type = "s3"
    }
  }

  default_origin_id = "${var.environment}-nginx-origin"

  ordered_cache_behaviors = [
    {
      path_pattern     = "/avatars/*"
      target_origin_id = "${var.environment}-s3-origin"
    }
  ]

  comment = "${var.environment} CloudFront HTTPS distribution"

  tags = {
    Name        = "${var.environment}-cloudfront"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_policy" "cloudfront_avatars" {
  bucket = module.s3.bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontOAIRead"
        Effect = "Allow"
        Principal = {
          AWS = module.cloudfront.origin_access_identity_iam_arn
        }
        Action   = "s3:GetObject"
        Resource = "${module.s3.bucket_arn}/*"
      }
    ]
  })
}

module "s3" {
  source = "../../modules/s3"

  bucket_name   = "${var.environment}-static-assets"
  acl           = "private"
  versioning    = false
  sse_algorithm = "AES256"

  tags = {
    Name        = "${var.environment}-s3"
    Environment = var.environment
  }
}

resource "aws_route" "private_nat" {
  route_table_id         = module.vpc.private_route_table_id
  destination_cidr_block = "0.0.0.0/0"
  instance_id            = module.ec2_nginx.instance_id
}