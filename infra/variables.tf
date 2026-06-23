variable "aws_region" {
  type = string
}

variable "glue_scripts_bucket_base_name" {
  type    = string
  default = "glue-scripts"
}

variable "pipeline_data_bucket_base_name" {
  type    = string
  default = "pipeline-data"
}

variable "rds_identifier_base_name" {
  type    = string
  default = "pg-sink"
}

variable "glue_job1_base_name" {
  type    = string
  default = "staging-transform"
}

variable "glue_job2_base_name" {
  type    = string
  default = "load-to-postgres"
}

variable "glue_role_base_name" {
  type    = string
  default = "glue-role"
}

variable "rds_security_group_base_name" {
  type    = string
  default = "rds-sg"
}

variable "rds_subnet_group_base_name" {
  type    = string
  default = "rds-subnet-group"
}

variable "rds_parameter_group_base_name" {
  type    = string
  default = "rds-pg"
}

variable "rds_db_name" {
  type = string
}

variable "rds_username" {
  type = string
}

variable "rds_password" {
  type      = string
  sensitive = true
}

variable "rds_engine_version" {
  type    = string
  default = "15.8"
}

variable "rds_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "rds_allocated_storage" {
  type    = number
  default = 20
}

variable "rds_target_table" {
  type    = string
  default = "final_dataset"
}
