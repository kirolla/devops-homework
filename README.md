# Lesson 5 - Terraform Infrastructure

Цей проєкт створює базову інфраструктуру на AWS за допомогою Terraform з модульним підходом.

## Структура проєкту

- main.tf — підключення модулів s3-backend, vpc, ecr.
- backend.tf — налаштування S3-бекенду з блокуванням через DynamoDB.
- outputs.tf — загальні вихідні дані.

## Модулі

### s3-backend
Створює S3-бакет (версіювання + шифрування AES256 + public access block) і таблицю DynamoDB (hash_key = LockID, тип S) для блокування стейту.

Змінні: bucket_name, table_name
Outputs: bucket_url, dynamodb_table_name

### vpc
Створює VPC, 3 публічні та 3 приватні підмережі, Internet Gateway, NAT Gateway з Elastic IP, окремі route tables з асоціаціями.

Змінні: vpc_cidr_block, public_subnets, private_subnets, availability_zones, vpc_name
Outputs: vpc_id, public_subnet_ids, private_subnet_ids

### ecr
Створює ECR-репозиторій зі scan_on_push та політикою доступу.

Змінні: ecr_name, scan_on_push
Outputs: repository_url

## Команди

terraform init
terraform plan
terraform apply
terraform destroy

Важливо: ім'я S3-бакета має бути глобально унікальним і однаковим у backend.tf та main.tf. У блоці backend не можна використовувати змінні Terraform.
