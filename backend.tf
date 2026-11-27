terraform {
  backend "s3" {
    bucket         = "lesson5-tfstate-olgakirillova-2025"
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
