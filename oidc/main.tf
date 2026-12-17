locals {
    github_repo=[
        { user : "SakuraSher", repo : "portfolio", branch : "main" },
        { user : "SakuraSher", repo : "portfolio", branch : "*" }
        
        ]

    github_oidc_subjects = distinct([
        for r in local.github_repo : "repo:${r.user}/${r.repo}:ref:refs/heads/${r.branch}"
    ])       
}

resource "aws_iam_openid_connect_provider" "github_oidc_provider" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = ["sts.amazonaws.com"]

}

resource "aws_iam_role" "github_oidc_role"{
    name = "github-oidc-role"
    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Principal = {
                    Federated = aws_iam_openid_connect_provider.github_oidc_provider.arn
                }
                Action = "sts:AssumeRoleWithWebIdentity"
                Condition = {
                    StringLike = {
                        "token.actions.githubusercontent.com:aud" : "sts.amazonaws.com"
                        "token.actions.githubusercontent.com:sub" : local.github_oidc_subjects
                    }
                }
            }
        ]
    })
    tags ={
        Name = "GitHub-Actions-aws-aug26"
    }
}



resource "aws_iam_role_policy_attachment" "github_oidc" {
    role       = aws_iam_role.github_oidc_role.name
    policy_arn =  "arn:aws:iam::aws:policy/AdministratorAccess"
                
}
output "github-arn"{
    value = aws_iam_role.github_oidc_role.arn
}

output "sub" {
  value = local.github_oidc_subjects
}