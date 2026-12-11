terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
  }
}

resource "aws_iam_user" "user" {
  for_each = var.users

  name                 = each.value.name
  path                 = each.value.path
  force_destroy        = each.value.force_destroy
  permissions_boundary = each.value.permissions_boundary
  tags                 = merge(var.tags, each.value.tags)
}

resource "aws_iam_group" "developers" {
  count = var.group_name != null ? 1 : 0
  name  = var.group_name
}

resource "aws_iam_user_group_membership" "developers" {
  for_each = var.group_name != null ? aws_iam_user.user : {}
  user     = each.value.name
  groups   = [aws_iam_group.developers[0].name]
}

resource "aws_iam_group_policy" "developers_inline" {
  count = var.group_name != null ? 1 : 0
  name  = "developer-policy"
  group = aws_iam_group.developers[0].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ec2:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["iam:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["cloudfront:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["route53:*", "acm:*"]
        Resource = "*"
      }
    ]
  })
}