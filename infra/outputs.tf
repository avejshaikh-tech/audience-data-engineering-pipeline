output "AWS_ROLE_ARN" {
  value = aws_iam_role.deploy.arn
}

output "AWS_REGION" {
  value = var.aws_region
}

output "ECR_REPOSITORY_URL" {
  value = aws_ecr_repository.app.repository_url
}

output "INSTANCE_ID" {
  value = aws_instance.app.id
}

output "LOG_GROUP" {
  value = aws_cloudwatch_log_group.app.name
}
