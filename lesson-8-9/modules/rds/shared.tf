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
# Parameter Group для звичайної RDS (use_aurora = false)
###############################################################################

resource "aws_db_parameter_group" "this" {
  count = var.use_aurora ? 0 : 1

  name        = "${var.name}-pg"
  family      = var.parameter_group_family
  description = "Parameter group for ${var.name} (RDS)"

  parameter {
    name  = "max_connections"
    value = var.max_connections
  }

  parameter {
    name  = "log_statement"
    value = var.log_statement
  }

  parameter {
    name  = "work_mem"
    value = var.work_mem
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-pg"
    Environment = var.environment
  })
}

###############################################################################
# Cluster Parameter Group для Aurora (use_aurora = true)
###############################################################################

resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora ? 1 : 0

  name        = "${var.name}-cluster-pg"
  family      = var.parameter_group_family
  description = "Cluster parameter group for ${var.name} (Aurora)"

  parameter {
    name  = "max_connections"
    value = var.max_connections
  }

  parameter {
    name  = "log_statement"
    value = var.log_statement
  }

  parameter {
    name  = "work_mem"
    value = var.work_mem
  }

  tags = merge(var.tags, {
    Name        = "${var.name}-cluster-pg"
    Environment = var.environment
  })
}
