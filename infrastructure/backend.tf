terraform {
  backend "s3" {
    key     = "final-project/infrastructure/terraform.tfstate"
    region  = "eu-north-1"
    encrypt = true
  }
}
