###############################################################################
# DB Subnet Group — створюється завжди
###############################################################################

resource "aws_db_subnet_group" "this" {
  name        = "${var.name}-subnet-group"
  description = "Subnet group for ${var.name}"
  subnet_ids  = var.subnet_ids

  tags = merge(var.tags, {
    Name        = "${var.name}-subnet-group"
    Environment = var.environment
  })
}

###############################################################################
# Security Group — створюється завжди
###############################################################################

resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name} database"
  vpc_id      = var.vpc_id

  ingress {
    description = "DB access from allowed CIDRs"
    from_port   = var.db_port
    to_port     = var.db_port
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  dynamic "ingress" {
    for_each = toset(var.allowed_security_group_ids)
    content {
      description              = "DB access from allowed Security Groups"
      from_port                = var.db_port
      to_port                  = var.db_port
      protocol                 = "tcp"
      security_groups          = [ingress.value]
    }
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-sg"
    Environment = var.environment
  })
}

###############################################################################
# Локальні прапори для умовної логіки
###############################################################################

locals {
  is_plain_postgres  = !var.use_aurora && var.engine == "postgres"
  is_plain_mysql     = !var.use_aurora && var.engine == "mysql"
  is_aurora_postgres = var.use_aurora && var.engine == "aurora-postgresql"
  is_aurora_mysql    = var.use_aurora && var.engine == "aurora-mysql"
}

###############################################################################
# Parameter Group для звичайної RDS (use_aurora = false)
# max_connections — для обох engine.
# log_statement + work_mem — тільки PostgreSQL.
###############################################################################

resource "aws_db_parameter_group" "this" {
  count = var.use_aurora ? 0 : 1

  name        = "${var.name}-pg"
  family      = var.parameter_group_family
  description = "Parameter group for ${var.name} (RDS ${var.engine})"

  dynamic "parameter" {
    for_each = { max_connections = var.max_connections }
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  dynamic "parameter" {
    for_each = local.is_plain_postgres ? {
      log_statement = var.log_statement
      work_mem      = var.work_mem
    } : {}
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-pg"
    Environment = var.environment
  })
}

###############################################################################
# Aurora Cluster Parameter Group (use_aurora = true)
# Лише параметри рівня кластера.
# Aurora PostgreSQL: log_statement — cluster-level.
# Aurora MySQL: поки без додаткових cluster-параметрів.
###############################################################################

resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora ? 1 : 0

  name        = "${var.name}-cluster-pg"
  family      = var.parameter_group_family
  description = "Cluster parameter group for ${var.name} (${var.engine})"

  dynamic "parameter" {
    for_each = local.is_aurora_postgres ? { log_statement = var.log_statement } : {}
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-cluster-pg"
    Environment = var.environment
  })
}

###############################################################################
# Aurora Instance Parameter Group (use_aurora = true)
# Для writer instance.
# max_connections — для обох Aurora engine.
# work_mem — тільки Aurora PostgreSQL.
###############################################################################

resource "aws_db_parameter_group" "aurora_instance" {
  count = var.use_aurora ? 1 : 0

  name        = "${var.name}-instance-pg"
  family      = replace(var.parameter_group_family, "aurora-", "")
  description = "Instance parameter group for ${var.name} (${var.engine})"

  dynamic "parameter" {
    for_each = { max_connections = var.max_connections }
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  dynamic "parameter" {
    for_each = local.is_aurora_postgres ? { work_mem = var.work_mem } : {}
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-instance-pg"
    Environment = var.environment
  })
}
