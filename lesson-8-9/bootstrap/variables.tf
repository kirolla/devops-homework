variable "aws_region" {
  description = "AWS region for Terraform backend resources"
  type        = string
  default     = "eu-central-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform state"
  type        = string
  default     = "lesson-8-9-tfstate-171379772789-eu-central-1"
}

variable "dynamodb_table_name" {
  description = "DynamoDB table for Terraform state locking"
  type        = string
  default     = "lesson-8-9-terraform-locks"
}

variable "project_name" {
  description = "Project name used for resource tags"
  type        = string
  default     = "lesson-8-9"
}
