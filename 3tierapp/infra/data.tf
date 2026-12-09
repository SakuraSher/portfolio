# data "aws_kms_alias" "rds_kms_alias" {
#   name = "alias/aws/secretsmanager"
# }

data "aws_vpc" "default" {
    filter {
        name = "tag:Name"
        values = [var.vpc_name]
    }
}