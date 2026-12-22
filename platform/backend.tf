terraform {
  backend "s3" {
    key     = "final-project/platform/terraform.tfstate"
    region  = "eu-north-1"
    encrypt = true
  }
}
