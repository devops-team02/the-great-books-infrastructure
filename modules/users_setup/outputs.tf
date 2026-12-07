output "user_names" {
  description = "Map of user key to IAM user name."
  value       = { for k, u in aws_iam_user.user : k => u.name }
}