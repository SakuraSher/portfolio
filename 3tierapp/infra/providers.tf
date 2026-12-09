provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project = "3tierapp"
    }
  }
}