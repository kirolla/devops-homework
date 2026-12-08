terraform {
  backend "s3" {
    bucket         = "lesson7-tfstate-olgakirillova-2025"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "terraform-locks-lesson7"
    encrypt        = true
  }
}
