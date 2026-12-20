###############################################################################
# Aurora Cluster (use_aurora = true)
###############################################################################

resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.name

  # Engine
  engine         = var.engine
  engine_version = var.engine_version

  # Database
  database_name   = var.db_name
  master_username = var.username
  master_password = var.password
  port            = var.db_port

  # Network
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  # Parameter group
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.this[0].name

  # Backups
  backup_retention_period      = 7
  preferred_backup_window      = "03:00-04:00"
  preferred_maintenance_window = "Mon:04:00-Mon:05:00"

  # Lifecycle
  skip_final_snapshot = var.skip_final_snapshot
  deletion_protection = var.deletion_protection

  # Encryption
  storage_encrypted = true

  tags = merge(var.tags, {
    Name        = var.name
    Environment = var.environment
  })
}

###############################################################################
# Aurora writer instance
###############################################################################

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier         = "${var.name}-writer"
  cluster_identifier = aws_rds_cluster.this[0].id

  engine         = aws_rds_cluster.this[0].engine
  engine_version = aws_rds_cluster.this[0].engine_version
  instance_class = var.instance_class

  # Instance-level parameter group (work_mem, max_connections)
  db_parameter_group_name = aws_db_parameter_group.aurora_instance[0].name

  # Monitoring
  performance_insights_enabled = true

  tags = merge(var.tags, {
    Name        = "${var.name}-writer"
    Environment = var.environment
    Role        = "writer"
  })
}
