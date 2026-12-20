###############################################################################
# Звичайна RDS instance (use_aurora = false)
###############################################################################

resource "aws_db_instance" "this" {
  count = var.use_aurora ? 0 : 1

  identifier = var.name

  # Engine
  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class

  # Storage
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  # High availability
  multi_az = var.multi_az

  # Database
  db_name  = var.db_name
  username = var.username
  password = var.password
  port     = var.db_port

  # Network
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  publicly_accessible    = false

  # Parameter group
  parameter_group_name = aws_db_parameter_group.this[0].name

  # Backups
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Lifecycle
  skip_final_snapshot = var.skip_final_snapshot
  deletion_protection = var.deletion_protection

  # Monitoring
  # Enhanced Monitoring вимкнено (monitoring_interval = 0), щоб не створювати IAM Role.
  # Performance Insights працює незалежно і не потребує додаткової ролі.
  performance_insights_enabled = true
  monitoring_interval          = 0

  tags = merge(var.tags, {
    Name        = var.name
    Environment = var.environment
  })
}
