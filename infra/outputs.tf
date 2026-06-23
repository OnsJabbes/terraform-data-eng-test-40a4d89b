output "random_suffix" {
  value = random_string.suffix.result
}

output "glue_scripts_bucket_name" {
  value = aws_s3_bucket.glue_scripts.bucket
}

output "glue_scripts_bucket_arn" {
  value = aws_s3_bucket.glue_scripts.arn
}

output "pipeline_data_bucket_name" {
  value = aws_s3_bucket.pipeline_data.bucket
}

output "pipeline_data_bucket_arn" {
  value = aws_s3_bucket.pipeline_data.arn
}

output "glue_test_script_s3_uri_job1" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_job1_test_script.key}"
}

output "glue_test_script_s3_uri_job2" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_job2_test_script.key}"
}

output "glue_job1_name" {
  value = aws_glue_job.job1.name
}

output "glue_job1_arn" {
  value = aws_glue_job.job1.arn
}

output "glue_job2_name" {
  value = aws_glue_job.job2.name
}

output "glue_job2_arn" {
  value = aws_glue_job.job2.arn
}

output "rds_address" {
  value = aws_db_instance.main.address
}

output "rds_db_name" {
  value = aws_db_instance.main.db_name
}

output "rds_username" {
  value = aws_db_instance.main.username
}

output "rds_password" {
  value     = aws_db_instance.main.password
  sensitive = true
}

output "rds_endpoint" {
  value = aws_db_instance.main.endpoint
}

output "rds_port" {
  value = aws_db_instance.main.port
}

output "rds_instance_arn" {
  value = aws_db_instance.main.arn
}

output "rds_instance_id" {
  value = aws_db_instance.main.id
}
