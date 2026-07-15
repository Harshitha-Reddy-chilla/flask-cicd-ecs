output "ecr_repository_url" {
  description = "The URL of the ECR repository — you'll push Docker images here"
  value       = aws_ecr_repository.app.repository_url
}

output "ecr_repository_name" {
  description = "The name of the ECR repository"
  value       = aws_ecr_repository.app.name
}

##############################################
# Day 3 addition: app URL
##############################################

output "app_url" {
  description = "Public URL of the running app — open this in your browser"
  value       = "http://${aws_lb.main.dns_name}"
}
