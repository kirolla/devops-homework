provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "devops-final"
      Environment = "dev"
      ManagedBy   = "terraform"
      Stack       = "infrastructure"
    }
  }
}
