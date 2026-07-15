##############################################
# ECR Repository — private Docker registry in AWS
##############################################

resource "aws_ecr_repository" "app" {
  name                 = var.project_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    # Automatically scans pushed images for known vulnerabilities
    scan_on_push = true
  }

  tags = {
    Name = "${var.project_name}-ecr"
  }
}

##############################################
# Lifecycle policy — automatically clean up old images
# so ECR storage doesn't grow forever (and cost creep up)
##############################################

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep only the last 5 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 5
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
