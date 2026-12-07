provider "aws" {
  region = "ap-south-1"
  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project
    }
  }
}