variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix used for tagging and naming resources"
  type        = string
  default     = "flask-cicd-app"
}

##############################################
# Day 3 additions: ECS + Fargate
##############################################

variable "ecr_repository_url" {
  description = "The ECR repository URL to pull the container image from (from Day 2's output)"
  type        = string
}

variable "container_port" {
  description = "Port the Flask app listens on inside the container"
  type        = number
  default     = 5000
}

variable "task_cpu" {
  description = "CPU units for the Fargate task (256 = 0.25 vCPU, free-tier friendly)"
  type        = string
  default     = "256"
}

variable "task_memory" {
  description = "Memory in MB for the Fargate task"
  type        = string
  default     = "512"
}

variable "desired_count" {
  description = "How many copies of the container to keep running"
  type        = number
  default     = 1
}
