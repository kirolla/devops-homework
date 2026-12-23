###############################################################################
# Endpoint / port / database — універсальні для обох режимів
###############################################################################

output "endpoint" {
  description = "Хост для підключення до БД (Aurora cluster endpoint або RDS address)"
  value = coalesce(
    one(aws_rds_cluster.this[*].endpoint),
    one(aws_db_instance.this[*].address)
  )
}

output "port" {
  description = "Порт БД"
  value = coalesce(
    one(aws_rds_cluster.this[*].port),
    one(aws_db_instance.this[*].port)
  )
}

output "database_name" {
  description = "Імʼя початкової бази даних"
  value = coalesce(
    one(aws_rds_cluster.this[*].database_name),
    one(aws_db_instance.this[*].db_name)
  )
}

###############################################################################
# Ідентифікатори ресурсів
###############################################################################

output "cluster_id" {
  description = "ID Aurora-кластера (null, якщо use_aurora = false)"
  value       = one(aws_rds_cluster.this[*].id)
}

output "instance_id" {
  description = "ID звичайної RDS instance (null, якщо use_aurora = true)"
  value       = one(aws_db_instance.this[*].id)
}

output "writer_instance_id" {
  description = "ID Aurora writer instance (null, якщо use_aurora = false)"
  value       = one(aws_rds_cluster_instance.writer[*].id)
}

output "arn" {
  description = "ARN кластера (Aurora) або instance (RDS)"
  value = coalesce(
    one(aws_rds_cluster.this[*].arn),
    one(aws_db_instance.this[*].arn)
  )
}

###############################################################################
# Мережа
###############################################################################

output "security_group_id" {
  description = "ID Security Group, створеної модулем"
  value       = aws_security_group.this.id
}

output "subnet_group_name" {
  description = "Імʼя DB Subnet Group"
  value       = aws_db_subnet_group.this.name
}

###############################################################################
# Діагностика
###############################################################################

output "engine" {
  description = "Фактичний engine, який використовується"
  value       = var.engine
}

output "use_aurora" {
  description = "Чи створено Aurora (для умовної логіки у викликаючому модулі)"
  value       = var.use_aurora
}

output "username" {
  description = "DB master username"
  value       = var.username
  sensitive   = true
}

output "password" {
  description = "DB master password"
  value       = var.password
  sensitive   = true
}
