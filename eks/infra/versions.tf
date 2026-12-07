terraform {
  required_version = ">= 1.15.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws",
      version = "~> 6.0"
    }
  }
  # backend "s3" {
  #     bucket         = "my-terraform-state-bucket"
  #     key            = "eks/infra/terraform.tfstate"
  #     region         = "ap-south-1"
  #     encrypt        = true
  # }
}