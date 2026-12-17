provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project = "3tierapp"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

