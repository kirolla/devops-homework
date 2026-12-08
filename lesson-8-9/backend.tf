terraform {
  backend "s3" {
    bucket         = "lesson-8-9-tfstate-kirolla-2026"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "lesson-8-9-tf-locks"
    encrypt        = true
  }
}
