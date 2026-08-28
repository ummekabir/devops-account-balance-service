# Supplementary IaC snippet: defines the staging environment's compute and
# database tier declaratively so that staging and production are built from
# the same reviewed, version-controlled definition (Part 4).

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {
    bucket         = "fintech-devops-tfstate"
    key            = "account-balance-service/staging.tfstate"
    region         = "eu-west-2"
    dynamodb_table = "tfstate-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = "eu-west-2"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "staging"
}

resource "aws_ecs_cluster" "app_cluster" {
  name = "account-balance-service-${var.environment}"
}

resource "aws_ecs_task_definition" "app_task" {
  family                   = "account-balance-service"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  container_definitions = jsonencode([{
    name  = "account-balance-service"
    image = "account-balance-service:${var.environment}-latest"
    portMappings = [{ containerPort = 3000, protocol = "tcp" }]
  }])
}

resource "aws_db_instance" "app_db" {
  identifier             = "abs-${var.environment}"
  engine                 = "postgres"
  engine_version         = "15"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  multi_az               = var.environment == "production"
  skip_final_snapshot    = var.environment != "production"
  publicly_accessible    = false
  storage_encrypted      = true
}
