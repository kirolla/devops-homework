# Terraform module: RDS / Aurora

Універсальний модуль для створення бази даних у AWS. Через прапор `use_aurora`
створює або **Aurora Cluster** (+ writer instance), або **звичайну RDS instance**.
В обох режимах автоматично створюються:

- DB Subnet Group
- Security Group (доступ лише з дозволених CIDR)
- Parameter Group (окремий ресурс для RDS і для Aurora)

## Швидкий старт

~~~hcl
module "rds" {
  source = "./modules/rds"

  name        = "dev-db"
  environment = "dev"
  use_aurora  = false

  engine                 = "postgres"
  engine_version         = "15.4"
  parameter_group_family = "postgres15"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  multi_az               = false
  db_name                = "appdb"

  username = var.db_username
  password = var.db_password

  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  db_port             = 5432
  allowed_cidr_blocks = [var.vpc_cidr]

  max_connections = "100"
  log_statement   = "all"
  work_mem        = "4MB"

  skip_final_snapshot = true
  deletion_protection = false
}
~~~

## Перемикання між Aurora і звичайною RDS

Єдиний прапор — `use_aurora`:

| `use_aurora` | Що створюється | Обовʼязкові змінні |
|---|---|---|
| `false` (default) | `aws_db_instance` + `aws_db_parameter_group` | `engine = "postgres"` або `"mysql"`, `parameter_group_family = "postgres15"` |
| `true` | `aws_rds_cluster` + `aws_rds_cluster_instance` (writer) + `aws_rds_cluster_parameter_group` | `engine = "aurora-postgresql"` або `"aurora-mysql"`, `parameter_group_family = "aurora-postgresql15"` |

Приклад Aurora:

~~~hcl
module "rds" {
  source = "./modules/rds"

  name        = "prod-db"
  use_aurora  = true

  engine                 = "aurora-postgresql"
  engine_version         = "15.4"
  parameter_group_family = "aurora-postgresql15"
  instance_class         = "db.r6g.large"

  # ... решта змінних як у прикладі вище
}
~~~

⚠️ **Не можна** змішувати: `use_aurora = true` з `engine = "postgres"` або `parameter_group_family = "postgres15"`.
Для Aurora `family` **обовʼязково** має префікс `aurora-`.

## Змінні

### Загальні

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `name` | `string` | — (обовʼязкова) | Базове імʼя для всіх ресурсів (identifier, subnet group, SG, parameter group) |
| `environment` | `string` | `"dev"` | Середовище (додається до тегів) |
| `tags` | `map(string)` | `{}` | Додаткові теги для всіх ресурсів |

### Вибір типу БД

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `use_aurora` | `bool` | `false` | `true` — Aurora Cluster, `false` — звичайна RDS instance |

### Engine

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `engine` | `string` | `"postgres"` | `postgres`, `mysql` (RDS) або `aurora-postgresql`, `aurora-mysql` (Aurora) |
| `engine_version` | `string` | `"15.4"` | Версія engine |
| `parameter_group_family` | `string` | `"postgres15"` | Родина parameter group. Для Aurora — з префіксом `aurora-` |
| `instance_class` | `string` | `"db.t3.micro"` | Клас інстансу |
| `allocated_storage` | `number` | `20` | Розмір диску в GB (тільки для звичайної RDS) |
| `multi_az` | `bool` | `false` | Multi-AZ (тільки для звичайної RDS) |
| `db_name` | `string` | `"appdb"` | Імʼя початкової бази даних |

### Креденшели

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `username` | `string` (sensitive) | — (обовʼязкова) | Майстер-користувач БД |
| `password` | `string` (sensitive) | — (обовʼязкова) | Пароль майстер-користувача |

### Мережа

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `vpc_id` | `string` | — (обовʼязкова) | ID VPC |
| `subnet_ids` | `list(string)` | — (обовʼязкова) | ID підмереж для DB Subnet Group (зазвичай приватні) |
| `db_port` | `number` | `5432` | Порт БД (5432 — postgres, 3306 — mysql) |
| `allowed_cidr_blocks` | `list(string)` | `["10.0.0.0/16"]` | CIDR, яким дозволено підключатися до БД |

### Parameter Group

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `max_connections` | `string` | `"100"` | Параметр `max_connections` |
| `log_statement` | `string` | `"all"` | Параметр `log_statement` (`none`, `ddl`, `mod`, `all`) |
| `work_mem` | `string` | `"4MB"` | Параметр `work_mem` (тільки для PostgreSQL) |

### Lifecycle

| Імʼя | Тип | Default | Опис |
|---|---|---|---|
| `skip_final_snapshot` | `bool` | `true` | Пропускати фінальний снепшот при видаленні (true для навчальних середовищ) |
| `deletion_protection` | `bool` | `false` | Захист від видалення (для prod рекомендується `true`) |

## Outputs

| Імʼя | Опис |
|---|---|
| `endpoint` | Хост для підключення (Aurora cluster endpoint або RDS address) |
| `port` | Порт БД |
| `database_name` | Імʼя початкової БД |
| `cluster_id` | ID Aurora-кластера (`null`, якщо `use_aurora = false`) |
| `instance_id` | ID звичайної RDS instance (`null`, якщо `use_aurora = true`) |
| `writer_instance_id` | ID Aurora writer instance (`null`, якщо `use_aurora = false`) |
| `arn` | ARN кластера або instance |
| `security_group_id` | ID Security Group, створеної модулем |
| `subnet_group_name` | Імʼя DB Subnet Group |
| `engine` | Фактичний engine |
| `use_aurora` | Чи створено Aurora |

Outputs `endpoint`, `port`, `database_name`, `arn` працюють **в обох режимах** (через `coalesce` + `one`), тому викликаючий код не потребує `if use_aurora`.

## Як змінити параметри

### Змінити engine (PostgreSQL → MySQL)

~~~hcl
engine                 = "mysql"
engine_version         = "8.0.35"
parameter_group_family = "mysql8.0"
db_port                = 3306
~~~

Модуль автоматично враховує різницю параметрів: для MySQL передається лише
`max_connections` (без PostgreSQL-специфічних `log_statement` і `work_mem`).

### Змінити клас інстансу

~~~hcl
instance_class = "db.r6g.large"   # замість db.t3.micro
~~~

### Змінити параметри Parameter Group

~~~hcl
max_connections = "500"
log_statement   = "ddl"
work_mem        = "16MB"
~~~

### Перемкнути на Aurora

~~~hcl
use_aurora             = true
engine                 = "aurora-postgresql"
engine_version         = "15.4"
parameter_group_family = "aurora-postgresql15"
~~~

## Parameter Groups за engine

Модуль створює різні набори параметрів залежно від engine:

| Режим | Cluster PG | Instance PG | Параметри |
|---|---|---|---|
| RDS PostgreSQL | — | `aws_db_parameter_group.this` | `max_connections`, `log_statement`, `work_mem` |
| RDS MySQL | — | `aws_db_parameter_group.this` | тільки `max_connections` |
| Aurora PostgreSQL | `aws_rds_cluster_parameter_group.this` | `aws_db_parameter_group.aurora_instance` | cluster: `log_statement`; instance: `max_connections`, `work_mem` |
| Aurora MySQL | `aws_rds_cluster_parameter_group.this` | `aws_db_parameter_group.aurora_instance` | cluster: (порожній); instance: `max_connections` |

Це дозволяє коректно використовувати модуль з усіма чотирма комбінаціями engine без помилок «непідтримуваний параметр».

## Обмеження

- **Reader instances для Aurora** не створюються — тільки writer. Щоб додати reader, достатньо додати ще один `aws_rds_cluster_instance` з `count = N` і `promotion_tier`.
- **Enhanced Monitoring** вимкнено (`monitoring_interval = 0`), щоб не створювати IAM-роль. Performance Insights працює незалежно і не потребує додаткової ролі.
- **Aurora Serverless v2** не підтримується — модуль створює provisioned-інстанси.

## Видалення

Для навчальних середовищ:

~~~hcl
skip_final_snapshot = true
deletion_protection = false
~~~

Тоді `terraform destroy` видалить БД без помилок. Для продакшн:

~~~hcl
skip_final_snapshot = false
deletion_protection = true
~~~

⚠️ Не забувайте: після `terraform destroy` основного стеку **спочатку** видаліть ресурси основного стеку, **потім** — S3-бакет і DynamoDB-таблицю, які зберігають стейт. Інакше втратите можливість керувати інфраструктурою.

## Перевірка сумісності engine

Модуль містить `validation` на `engine` і `parameter_group_family`, які перевіряють
відповідність `use_aurora`. Некоректні комбінації відхиляються ще на етапі `terraform validate`:

~~~hcl
# ❌ Буде помилка validation
use_aurora = true
engine     = "postgres"

# ✅ Коректно
use_aurora = true
engine     = "aurora-postgresql"
parameter_group_family = "aurora-postgresql15"
~~~

Перевірені сценарії:

| `use_aurora` | `engine` | `parameter_group_family` |
|---|---|---|
| `false` | `postgres` | `postgres15` |
| `false` | `mysql` | `mysql8.0` |
| `true` | `aurora-postgresql` | `aurora-postgresql15` |
| `true` | `aurora-mysql` | `aurora-mysql8.0` |

## Технічні деталі: Aurora Parameter Groups

### Чому `family` для instance PG — без префікса `aurora-`

AWS використовує **різні family** для cluster і instance parameter groups Aurora:

| Ресурс | Family (Aurora PostgreSQL 15) | Family (Aurora MySQL 8.0) |
|---|---|---|
| `aws_rds_cluster_parameter_group` | `aurora-postgresql15` | `aurora-mysql8.0` |
| `aws_db_parameter_group` (instance) | `postgres15` | `mysql8.0` |

Тому в модулі:

~~~hcl
# cluster PG — family з префіксом aurora-
family = var.parameter_group_family                    # aurora-postgresql15

# instance PG — family БЕЗ префікса aurora-
family = replace(var.parameter_group_family, "aurora-", "")  # postgres15
~~~

Якщо передати `aurora-postgresql15` в `aws_db_parameter_group` (instance-level), AWS поверне помилку `InvalidParameterValue: Invalid DB parameter group family`. Тому `replace()` — не спрощення, а **необхідність**.

Перевірка через AWS CLI:

~~~bash
# RDS instance parameter group families (включно з Aurora instance PG)
aws rds describe-db-parameter-groups \
  --query "DBParameterGroups[].DBParameterGroupFamily" \
  --region eu-north-1 | sort -u

# Aurora cluster parameter group families
aws rds describe-db-cluster-parameter-groups \
  --query "DBClusterParameterGroups[].DBClusterParameterGroupFamily" \
  --region eu-north-1 | sort -u
~~~

### Розподіл параметрів Aurora PostgreSQL

AWS розділяє параметри Aurora PostgreSQL на **cluster-level** і **instance-level**:

| Параметр | Рівень | Parameter Group | Обґрунтування |
|---|---|---|---|
| `log_statement` | cluster | `aws_rds_cluster_parameter_group` | Загальний для всього кластера |
| `work_mem` | instance | `aws_db_parameter_group.aurora_instance` | Памʼять backend-процесу на інстансі |
| `max_connections` | instance | `aws_db_parameter_group.aurora_instance` | Кількість зʼєднань на інстанс |

Перевірка через AWS CLI:

~~~bash
# instance-level (очікуємо work_mem і max_connections)
aws rds describe-db-parameters \
  --db-parameter-group-name default.postgres15 \
  --query "Parameters[?ParameterName=='work_mem' || ParameterName=='max_connections'].ParameterName" \
  --region eu-north-1

# cluster-level (очікуємо log_statement)
aws rds describe-db-cluster-parameters \
  --db-cluster-parameter-group-name default.aurora-postgresql15 \
  --query "Parameters[?ParameterName=='log_statement'].ParameterName" \
  --region eu-north-1
~~~

### Порівняння з Aurora MySQL

| Параметр | Рівень | Примітка |
|---|---|---|
| `log_statement` | — | Не існує в MySQL; використовується `general_log` |
| `work_mem` | — | Не існує в MySQL |
| `max_connections` | instance | Доступний |

Тому для Aurora MySQL модуль передає лише `max_connections` в instance PG, а cluster PG залишається порожнім.

### Instance class для Aurora

Мінімальний підтримуваний клас для Aurora — `db.t3.medium` (або `db.t4g.medium`). `db.t3.micro` **не підтримується** Aurora. У `main.tf` це враховано:

~~~hcl
instance_class = var.use_aurora ? "db.t3.medium" : "db.t3.micro"
~~~

Перевірка підтримуваних класів:

~~~bash
aws rds describe-orderable-db-instance-options \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --query "OrderableDBInstanceOptions[].DBInstanceClass" \
  --region eu-north-1
~~~
