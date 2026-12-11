terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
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

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

resource "aws_route53_zone" "main" {
  name = var.domain_name
}

resource "aws_acm_certificate" "cloudfront" {
  provider                  = aws.us_east_1
  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cloudfront.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

resource "aws_acm_certificate_validation" "cloudfront" {
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.cloudfront.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}

resource "aws_route53_record" "app" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = module.cloudfront.domain_name
    zone_id                = module.cloudfront.hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "origin" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "origin.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [module.ec2_nginx.public_ip]
}

data "aws_ami" "base" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["golden-base-*"]
  }

  filter {
    name   = "tag:Role"
    values = ["base"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_ami" "lb" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["golden-lb-*"]
  }

  filter {
    name   = "tag:Role"
    values = ["lb"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_ami" "app" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["golden-app-*"]
  }

  filter {
    name   = "tag:Role"
    values = ["app"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_ami" "postgres" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["golden-postgres-*"]
  }

  filter {
    name   = "tag:Role"
    values = ["postgres"]
  }

  filter {
    name   = "state"
    values = ["available"]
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
      from_port       = 80
      to_port         = 80
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id]
    },
    {
      description = "Consul LAN Gossip TCP"
      from_port   = 8301
      to_port     = 8301
      protocol    = "tcp"
      cidr_blocks = [var.vpc_cidr]
    },
    {
      description = "Consul LAN Gossip UDP"
      from_port   = 8301
      to_port     = 8301
      protocol    = "udp"
      cidr_blocks = [var.vpc_cidr]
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
    },
    {
      description = "Consul LAN Gossip TCP"
      from_port   = 8301
      to_port     = 8301
      protocol    = "tcp"
      cidr_blocks = [var.vpc_cidr]
    },
    {
      description = "Consul LAN Gossip UDP"
      from_port   = 8301
      to_port     = 8301
      protocol    = "udp"
      cidr_blocks = [var.vpc_cidr]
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
      description     = "Consul Server RPC from internal tiers"
      from_port       = 8300
      to_port         = 8300
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    },
    {
      description     = "Consul DNS TCP from internal tiers"
      from_port       = 8600
      to_port         = 8600
      protocol        = "tcp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    },
    {
      description     = "Consul DNS UDP from internal tiers"
      from_port       = 8600
      to_port         = 8600
      protocol        = "udp"
      security_groups = [module.sg_nginx.security_group_id, module.sg_app.security_group_id, module.sg_db.security_group_id]
    },
    {
      description = "Consul Serf LAN TCP from VPC"
      from_port   = 8301
      to_port     = 8301
      protocol    = "tcp"
      cidr_blocks = [var.vpc_cidr]
    },
    {
      description = "Consul Serf LAN UDP from VPC"
      from_port   = 8301
      to_port     = 8301
      protocol    = "udp"
      cidr_blocks = [var.vpc_cidr]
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

locals {
  ssm_user_data = <<-EOF
    #!/bin/bash
    set -e
    if ! systemctl is-active --quiet snap.amazon-ssm-agent.amazon-ssm-agent.service; then
      snap install amazon-ssm-agent --classic || true
      systemctl enable --now snap.amazon-ssm-agent.amazon-ssm-agent.service || true
    fi
  EOF

  nat_ssm_user_data = <<-EOF
    #!/bin/bash
    set -e
    sysctl -w net.ipv4.ip_forward=1
    echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-nat.conf
    IFACE=$(ip route show default | awk '/default/ {print $5; exit}')
    iptables -t nat -C POSTROUTING -o "$IFACE" -j MASQUERADE 2>/dev/null || iptables -t nat -A POSTROUTING -o "$IFACE" -j MASQUERADE
    if ! systemctl is-active --quiet snap.amazon-ssm-agent.amazon-ssm-agent.service; then
      snap install amazon-ssm-agent --classic || true
      systemctl enable --now snap.amazon-ssm-agent.amazon-ssm-agent.service || true
    fi
  EOF
}

module "ec2_nginx" {
  source = "../../modules/ec2"

  ami_id                      = data.aws_ami.lb.id
  instance_type               = var.instance_type
  subnet_id                   = module.vpc.public_subnet_id
  vpc_security_group_ids      = [module.sg_nginx.security_group_id]
  iam_instance_profile        = module.iam_ec2.instance_profile_name
  user_data                   = local.nat_ssm_user_data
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

  ami_id                 = data.aws_ami.app.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["app"]
  vpc_security_group_ids = [module.sg_app.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name
  user_data              = local.ssm_user_data

  tags = {
    Name = "${var.environment}-app-${each.key}"
    Role = "app"
  }
}

module "ec2_db" {
  source = "../../modules/ec2"

  ami_id                 = data.aws_ami.postgres.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["db"]
  vpc_security_group_ids = [module.sg_db.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name
  user_data              = local.ssm_user_data

  tags = {
    Name = "${var.environment}-db"
    Role = "db"
  }
}

module "ec2_consul" {
  source = "../../modules/ec2"

  ami_id                 = data.aws_ami.base.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.private_subnet_ids["consul"]
  vpc_security_group_ids = [module.sg_consul.security_group_id]
  iam_instance_profile   = module.iam_ec2.instance_profile_name
  user_data              = local.ssm_user_data

  tags = {
    Name          = "${var.environment}-consul"
    Role          = "consul"
    ConsulJoinTag = "the-great-books-dev"
  }
}

module "cloudfront" {
  source = "../../modules/cloudfront"

  aliases                = [var.domain_name]
  acm_certificate_arn    = aws_acm_certificate_validation.cloudfront.certificate_arn
  origin_protocol_policy = var.origin_protocol_policy

  origins = {
    "${var.environment}-nginx-origin" = {
      domain_name = aws_route53_record.origin.fqdn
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
        Sid    = "AllowCloudFrontServicePrincipalReadOnly"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${module.s3.bucket_arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = module.cloudfront.distribution_arn
          }
        }
      }
    ]
  })
}

module "s3" {
  source = "../../modules/s3"

  bucket_prefix = "${var.environment}-static-assets-"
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

moved {
  from = aws_s3_bucket.ssm_files
  to   = module.ssm_files.aws_s3_bucket.this
}

moved {
  from = aws_s3_bucket_versioning.ssm_files
  to   = module.ssm_files.aws_s3_bucket_versioning.this
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.ssm_files
  to   = module.ssm_files.aws_s3_bucket_server_side_encryption_configuration.this
}

module "ssm_files" {
  source = "../../modules/s3"

  bucket_prefix = "${var.environment}-ssm-files-"
  force_destroy = true
  versioning    = false
  sse_algorithm = "AES256"

  tags = {
    Name        = "${var.environment}-ssm-files"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ssm_files" {
  bucket = module.ssm_files.bucket_name

  rule {
    id     = "expire-ssm-transfer-files"
    status = "Enabled"

    expiration {
      days = 7
    }
  }
}

resource "aws_s3_bucket_public_access_block" "ssm_files" {
  bucket = module.ssm_files.bucket_name

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_iam_role_policy" "ec2_ssm_s3" {
  name = "${var.environment}-ec2-ssm-s3-access"
  role = module.iam_ec2.role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = module.ssm_files.bucket_arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${module.ssm_files.bucket_arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = "ec2:DescribeInstances"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "jenkins_ssm_s3" {
  name = "jenkins-ssm-s3-access"
  role = "ec2-jenkins-role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:StartSession",
          "ssm:TerminateSession",
          "ssm:ResumeSession",
          "ssm:DescribeSessions",
          "ssm:DescribeInstanceInformation"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = module.ssm_files.bucket_arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${module.ssm_files.bucket_arn}/*"
      }
    ]
  })
}