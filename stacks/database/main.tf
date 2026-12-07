# Postgres in the private subnets. Nothing is allowed to connect to it yet: the
# security group has no inbound rules. Connecting a service (employee-service) is
# the next step, done on purpose later (by hand or by tak). Where everything is
# gets written to Parameter Store under /<name>/database/.

data "aws_ssm_parameter" "vpc_id" {
  name = "/${var.name}/network/vpc_id"
}

data "aws_ssm_parameter" "private_subnet_ids" {
  name = "/${var.name}/network/private_subnet_ids"
}

locals {
  private_subnets = split(",", data.aws_ssm_parameter.private_subnet_ids.value)
}

resource "aws_security_group" "database" {
  name        = "${var.name}-postgres"
  description = "Postgres: no inbound rules until a service is connected"
  vpc_id      = data.aws_ssm_parameter.vpc_id.value
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-postgres"
  subnet_ids = local.private_subnets
}

resource "aws_db_instance" "this" {
  identifier = "${var.name}-postgres"

  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage_gb
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = "app_admin"
  # AWS creates the password and keeps it in Secrets Manager (no password in code).
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.database.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period    = 0 # sandbox: no backups, so destroy is quick and leaves nothing
  deletion_protection        = false
  apply_immediately          = true
  auto_minor_version_upgrade = true

  skip_final_snapshot       = !var.final_snapshot
  final_snapshot_identifier = var.final_snapshot ? "${var.name}-postgres-final" : null
  copy_tags_to_snapshot     = true
}

# --- Registry for tak: where everything is ---------------------------------------

resource "aws_ssm_parameter" "endpoint" {
  name  = "/${var.name}/database/endpoint"
  type  = "String"
  value = aws_db_instance.this.address
}

resource "aws_ssm_parameter" "port" {
  name  = "/${var.name}/database/port"
  type  = "String"
  value = tostring(aws_db_instance.this.port)
}

resource "aws_ssm_parameter" "db_name" {
  name  = "/${var.name}/database/name"
  type  = "String"
  value = var.db_name
}

resource "aws_ssm_parameter" "secret_arn" {
  name  = "/${var.name}/database/master_secret_arn"
  type  = "String"
  value = aws_db_instance.this.master_user_secret[0].secret_arn
}

resource "aws_ssm_parameter" "security_group_id" {
  name  = "/${var.name}/database/security_group_id"
  type  = "String"
  value = aws_security_group.database.id
}
