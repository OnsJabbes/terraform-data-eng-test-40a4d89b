
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-data-eng-test-n7wbx8ge"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-data-eng-test-n7wbx8ge"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.11.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "random_string" "suffix" {
  length  = 16
  upper   = false
  special = false
}

locals {
  random_suffix             = random_string.suffix.result
  glue_scripts_bucket_name  = "${var.glue_scripts_bucket_base_name}-${local.random_suffix}"
  pipeline_data_bucket_name = "${var.pipeline_data_bucket_base_name}-${local.random_suffix}"
  rds_identifier            = "${var.rds_identifier_base_name}-${local.random_suffix}"
  glue_job1_name            = "${var.glue_job1_base_name}-${local.random_suffix}"
  glue_job2_name            = "${var.glue_job2_base_name}-${local.random_suffix}"
  glue_role_name            = "${var.glue_role_base_name}-${local.random_suffix}"
  rds_sg_name               = "${var.rds_security_group_base_name}-${local.random_suffix}"
}

resource "aws_s3_bucket" "glue_scripts" {
  bucket        = local.glue_scripts_bucket_name
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "glue_scripts" {
  bucket = aws_s3_bucket.glue_scripts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "glue_scripts" {
  bucket = aws_s3_bucket.glue_scripts.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket" "pipeline_data" {
  bucket        = local.pipeline_data_bucket_name
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "pipeline_data" {
  bucket = aws_s3_bucket.pipeline_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "pipeline_data" {
  bucket = aws_s3_bucket.pipeline_data.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_iam_role" "glue" {
  name = local.glue_role_name
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRole"
      Principal = {
        Service = "glue.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_security_group" "rds" {
  name        = local.rds_sg_name
  description = "Open PostgreSQL access for Glue testing"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port = 0
    to_port   = 65535
    protocol  = "tcp"
    self      = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "rds" {
  name       = "${var.rds_subnet_group_base_name}-${local.random_suffix}"
  subnet_ids = data.aws_subnets.default.ids
}

resource "aws_db_parameter_group" "rds_pg" {
  name   = "${var.rds_parameter_group_base_name}-${local.random_suffix}"
  family = "postgres15"

  parameter {
    name         = "rds.force_ssl"
    value        = "0"
    apply_method = "immediate"
  }
}

resource "aws_db_instance" "main" {
  identifier              = local.rds_identifier
  allocated_storage       = var.rds_allocated_storage
  db_name                 = var.rds_db_name
  engine                  = "postgres"
  engine_version          = var.rds_engine_version
  instance_class          = var.rds_instance_class
  username                = var.rds_username
  password                = var.rds_password
  port                    = 5432
  publicly_accessible     = true
  multi_az                = false
  skip_final_snapshot     = true
  apply_immediately       = true
  storage_encrypted       = true
  deletion_protection     = false
  vpc_security_group_ids  = [aws_security_group.rds.id]
  db_subnet_group_name    = aws_db_subnet_group.rds.name
  parameter_group_name    = aws_db_parameter_group.rds_pg.name
  backup_retention_period = 7
}

resource "aws_s3_object" "glue_job1_test_script" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = "scripts/job1_test.py"
  content_type = "text/x-python"
  content      = <<-EOF
import boto3
print("Glue job 1 TEST script")
EOF
}

resource "aws_s3_object" "glue_job2_test_script" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = "scripts/job2_test.py"
  content_type = "text/x-python"
  content      = <<-EOF
import boto3
print("Glue job 2 TEST script")
EOF
}

resource "aws_glue_job" "job1" {
  name         = local.glue_job1_name
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_job1_test_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--source_bucket"                    = aws_s3_bucket.pipeline_data.bucket
    "--staging_prefix"                   = "staging/job1/"
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_job1_test_script,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin
  ]
}

resource "aws_glue_job" "job2" {
  name         = local.glue_job2_name
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_job2_test_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--staged_bucket"                    = aws_s3_bucket.pipeline_data.bucket
    "--rds_host"                         = aws_db_instance.main.address
    "--rds_port"                         = tostring(aws_db_instance.main.port)
    "--rds_db_name"                      = aws_db_instance.main.db_name
    "--rds_username"                     = aws_db_instance.main.username
    "--rds_password"                     = var.rds_password
    "--target_table"                     = var.rds_target_table
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_job2_test_script,
    aws_db_instance.main,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin
  ]
}
