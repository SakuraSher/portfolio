resource "aws_ecr_repository" "ecr_repo_frontend" {
  name = "${var.project_name}-frontend-repo"
}

resource "aws_ecr_repository" "ecr_repo_backend" {
  name = "${var.project_name}-backend-repo"
}
