###############################################################################
# Загальні змінні
###############################################################################

variable "name" {
  description = "Базове імʼя для всіх ресурсів модуля (identifier, subnet group, SG, parameter group)"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,62}$", var.name))
    error_message = "name має починатися з літери, містити лише малі латинські літери, цифри та дефіс, до 63 символів."
  }
}

variable "environment" {
  description = "Назва середовища (dev, staging, prod) — додається до тегів"
  type        = string
  default     = "dev"
}

variable "tags" {
  description = "Додаткові теги для всіх ресурсів"
  type        = map(string)
  default     = {}
}

###############################################################################
# Вибір типу БД
###############################################################################

variable "use_aurora" {
  description = "true — створити Aurora Cluster; false — звичайну RDS instance"
  type        = bool
  default     = false
}

###############################################################################
# Параметри engine
###############################################################################

variable "engine" {
  description = "Тип БД. Для RDS: postgres, mysql. Для Aurora: aurora-postgresql, aurora-mysql"
  type        = string
  default     = "postgres"

  validation {
    condition = (
      (var.use_aurora && contains(["aurora-postgresql", "aurora-mysql"], var.engine)) ||
      (!var.use_aurora && contains(["postgres", "mysql"], var.engine))
    )
    error_message = "engine має відповідати use_aurora: aurora-postgresql/aurora-mysql для Aurora, postgres/mysql для звичайної RDS."
  }
}

variable "engine_version" {
  description = "Версія engine (наприклад, 15.4 для postgres, 8.0.35 для mysql)"
  type        = string
  default     = "15.20"
}

variable "parameter_group_family" {
  description = "Родина parameter group. Має відповідати engine: postgres→postgresNN, mysql→mysqlN.N, aurora-postgresql→aurora-postgresqlNN, aurora-mysql→aurora-mysqlN.N"
  type        = string
  default     = "postgres15"

  validation {
    condition = (
      (var.engine == "postgres" && can(regex("^postgres[0-9]+$", var.parameter_group_family))) ||
      (var.engine == "mysql" && can(regex("^mysql[0-9.]+$", var.parameter_group_family))) ||
      (var.engine == "aurora-postgresql" && can(regex("^aurora-postgresql[0-9]+$", var.parameter_group_family))) ||
      (var.engine == "aurora-mysql" && can(regex("^aurora-mysql[0-9.]+$", var.parameter_group_family)))
    )
    error_message = "parameter_group_family має відповідати engine: postgres→postgresNN, mysql→mysqlN.N, aurora-postgresql→aurora-postgresqlNN, aurora-mysql→aurora-mysqlN.N."
  }
}

variable "instance_class" {
  description = "Клас інстансу (наприклад, db.t3.micro, db.r6g.large)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Розмір диску в GB (тільки для звичайної RDS, для Aurora ігнорується)"
  type        = number
  default     = 20
}

variable "multi_az" {
  description = "Чи увімкнути Multi-AZ (тільки для звичайної RDS)"
  type        = bool
  default     = false
}

variable "db_name" {
  description = "Імʼя початкової бази даних"
  type        = string
  default     = "appdb"
}

###############################################################################
# Креденшели
###############################################################################

variable "username" {
  description = "Майстер-користувач БД"
  type        = string
  sensitive   = true
}

variable "password" {
  description = "Пароль майстер-користувача БД"
  type        = string
  sensitive   = true
}

###############################################################################
# Мережа
###############################################################################

variable "vpc_id" {
  description = "ID VPC, у якому створюється БД"
  type        = string
}

variable "subnet_ids" {
  description = "Список ID підмереж для DB Subnet Group (зазвичай приватні)"
  type        = list(string)
}

variable "db_port" {
  description = "Порт БД (5432 для postgres, 3306 для mysql)"
  type        = number
  default     = 5432
}

variable "allowed_cidr_blocks" {
  description = "CIDR-блоки, яким дозволено підключатися до БД"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "allowed_security_group_ids" {
  description = "Security Group ID, яким дозволено підключатися до БД (source_security_group_id)"
  type        = list(string)
  default     = []
}

###############################################################################
# Параметри Parameter Group
###############################################################################

variable "max_connections" {
  description = "Значення параметра max_connections"
  type        = string
  default     = "100"
}

variable "log_statement" {
  description = "Значення параметра log_statement (none, ddl, mod, all)"
  type        = string
  default     = "all"
}

variable "work_mem" {
  description = "Значення параметра work_mem (тільки для PostgreSQL)"
  type        = string
  default     = "4096"
}

###############################################################################
# Інше
###############################################################################

variable "skip_final_snapshot" {
  description = "Пропускати фінальний снепшот при видаленні (true для навчальних середовищ)"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Увімкнути захист від видалення (для prod рекомендується true)"
  type        = bool
  default     = false
}
