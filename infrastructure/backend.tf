terraform {
  backend "s3" {
    bucket         = "final-project-tfstate-35ba39d6"
    key            = "final-project/infrastructure/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "final-project-tf-locks"
    encrypt        = true
  }
}
