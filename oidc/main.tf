locals {
    github_repo = [
        { owner = "amulyashekhar", repo  = "portfolio", branch = "main"}
    ]


github_oidc_subjects = distinct([
    for r in local.github_repo:
    r.branch == "*" ?
    "repo:${r.owner}/${r.repo}:*" :
     "repo:${r.owner}/${r.repo}:ref:refs/heads/${r.branch}"
])
}


resource "aws_iam_openid_connect_provider" "github" {
    url = "https://token.actions.githubusercontent.com"
     client_id_list = ["sts.amazonaws.com"]
   

}


resource "aws_iam_role" "github_oidc"{
    name ="github-oidc-trust-policy"
    description = "Trust policy for GitHub OIDC provider"
    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Principal = {
                    Federated = aws_iam_openid_connect_provider.github.arn
                }
                Action = "sts:AssumeRoleWithWebIdentity"
                Condition = {
                    StringEquals = {
                        "token.actions.githubusercontent.com:aud" : "sts.amazonaws.com"
                    }
                    StringLike = {
                        "token.actions.githubusercontent.com:sub" : local.github_oidc_subjects
                    }
                }
            }
        ]
    })

}

resource "aws_iam_role_policy_attachment" "github_oidc_policy" {
   
    role = aws_iam_role.github_oidc.id
    policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

output "github_oidc_role_arn" {
    value = aws_iam_role.github_oidc.arn
}
