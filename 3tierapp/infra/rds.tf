resource "aws_subnet" "rds_subnet1" {
  vpc_id            = data.aws_vpc.default.id
  cidr_block        = "10.0.5.0/24"
  availability_zone = "${var.region}a"
}

resource "aws_subnet" "rds_subnet2" {
  vpc_id            = data.aws_vpc.default.id
  cidr_block        = "10.0.6.0/24"
  availability_zone = "${var.region}b"
}

resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "rds-3tier-subnet-group"
  subnet_ids = [aws_subnet.rds_subnet1.id, aws_subnet.rds_subnet2.id]
  tags = {
    Name = "rds-3tier-subnet-group"
  }
}
resource "random_password" "rds_password" {
  length           = 10
  special          = false
  override_special = "abcdgktyhtfAZVNNHDD1223434"
}

resource "aws_security_group" "rds_security_group" {
  name        = "rds-3tier-security-group"
  description = "Allow access to RDS instance"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]

  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


resource "aws_kms_key" "rds_kms_key" {
  description             = "KMS key for RDS encryption"
  #deletion_window_in_days = 7
  enable_key_rotation     = true
}

resource "aws_kms_alias" "rds_kms_alias" {
  name          = "alias/threetierdbrds"
  target_key_id = aws_kms_key.rds_kms_key.arn
}

resource "aws_db_instance" "rds_instance" {
  identifier             = "threetierdb"
  allocated_storage      = 20
  max_allocated_storage  = 50
  storage_type           = "gp2"
  storage_encrypted      = true
  engine                 = "postgres"
  engine_version         = "16.15"
  instance_class         = "db.t3.medium"
  username               = "portgres"
  password               = random_password.rds_password.result
  port                   = 5432
  publicly_accessible    = false
  multi_az               = false
  db_subnet_group_name   = aws_db_subnet_group.rds_subnet_group.name
  vpc_security_group_ids = [aws_security_group.rds_security_group.id]
  skip_final_snapshot    = true
  tags = {
    Name = "rds-3tier-instance"
  }
  db_name                    = "threetierdb"
  deletion_protection        = false
  auto_minor_version_upgrade = true
  kms_key_id                 = aws_kms_key.rds_kms_key.arn
  ca_cert_identifier         = "rds-ca-rsa2048-g1"

}


resource "aws_secretsmanager_secret" "rds_secret" {
  name                    = "db/threetier"
  recovery_window_in_days = 0
#   lifecycle {
#     create_before_destroy = true
#   }
}

resource "aws_secretsmanager_secret_version" "rds_secret_version" {
  secret_id     = aws_secretsmanager_secret.rds_secret.id
  secret_string = "postgres://${aws_db_instance.rds_instance.username}:${random_password.rds_password.result}@${aws_db_instance.rds_instance.address}:${aws_db_instance.rds_instance.port}/${aws_db_instance.rds_instance.db_name}"
}




