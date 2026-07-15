##############################################
# ECS Task Execution Role — lets ECS itself pull the image from
# ECR and send container logs to CloudWatch. This is NOT the same
# as permissions your app code needs — this is what the ECS agent
# needs to even start your container.
##############################################

resource "aws_iam_role" "ecs_execution" {
  name = "${var.project_name}-ecs-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-ecs-execution-role"
  }
}

# AWS-managed policy covering exactly what's needed: ECR pull + CloudWatch Logs
resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

##############################################
# CloudWatch Log Group — where your container's stdout/stderr goes
##############################################

resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 7 # keep it short to avoid cost creep on a learning project

  tags = {
    Name = "${var.project_name}-logs"
  }
}
