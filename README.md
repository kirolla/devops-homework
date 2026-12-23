# Final DevOps Project — Django on AWS EKS

Проєкт розгортає Django-застосунок в AWS EKS з повним CI/CD-циклом: Jenkins збирає образ через Kaniko і пушить в ECR, оновлює тег у `charts/django-app/values.yaml`, Argo CD синхронізує кластер з Git, Prometheus і Grafana збирають метрики, HPA масштабує поди за CPU.

## Архітектура

Інфраструктура розділена на три незалежні корені Terraform:

| Корінь | Що створює | Порядок застосування |
|---|---|---|
| `bootstrap/` | S3-бакет і DynamoDB для Terraform state | 1-й |
| `infrastructure/` | VPC, ECR, EKS, RDS/Aurora | 2-й |
| `platform/` | Jenkins, Argo CD, Monitoring (Helm) | 3-й |

Кожен корінь має свій `backend.tf` з окремим ключем у S3.

## Модулі

Усі Terraform-модулі лежать у кореневій папці `modules/` і використовуються з трьох стеків:

- `modules/vpc` — VPC, підмережі, Internet Gateway, NAT (використовується в `infrastructure/`)
- `modules/ecr` — ECR-репозиторій (використовується в `infrastructure/`)
- `modules/eks` — EKS-кластер, node group, OIDC, EBS CSI driver (використовується в `infrastructure/`)
- `modules/rds` — RDS PostgreSQL / Aurora (використовується в `infrastructure/`)
- `modules/jenkins` — Jenkins (Helm) (використовується в `platform/`)
- `modules/argo_cd` — Argo CD (Helm) + Helm-чарт для Application і Repository (використовується в `platform/`)
- `modules/monitoring` — kube-prometheus-stack + metrics-server (використовується в `platform/`)
- `modules/s3-backend` — S3 + DynamoDB для стейтів. **Не використовується в поточній конфігурації**: `bootstrap/main.tf` створює бакет і таблицю напряму. Модуль залишено для довідки та можливого рефакторингу `bootstrap/`.

## CI/CD

1. Jenkins Job `django-app` використовує Pipeline з `Django/Jenkinsfile`:
   - checkout SCM
   - автентифікація в ECR
   - збірка образу Kaniko з `Django/Dockerfile`, push в ECR під тегом `BUILD_NUMBER`
   - оновлення `charts/django-app/values.yaml` і push у `final-project`
2. Argo CD автоматично синхронізує `charts/django-app` з кластером (Automated, Prune, SelfHeal)
3. Deployment `django-app` у namespace `django` оновлюється з новим образом

## Розгортання

> **Перед `terraform apply` в `infrastructure/`** вкажіть свій IP у `terraform.tfvars`:
> ```
> eks_public_access_cidr = "<ваш IP>/32"
> ```
> Дефолт `127.0.0.1/32` безпечний, але робить EKS API недоступним з вашої машини.
> Дізнатися IP: `curl -s https://checkip.amazonaws.com`

    # 1. Bootstrap: створює S3 bucket і DynamoDB для state
    cd bootstrap
    terraform init
    terraform apply

    # 2. Infrastructure: backend підключається до створеного bucket
    cd ../infrastructure
    terraform init \
      -backend-config="bucket=$(terraform -chdir=../bootstrap output -raw s3_bucket)" \
      -backend-config="dynamodb_table=$(terraform -chdir=../bootstrap output -raw dynamodb_table)"
    terraform apply

    # 3. Platform: той самий bucket, інший key
    cd ../platform
    terraform init \
      -backend-config="bucket=$(terraform -chdir=../bootstrap output -raw s3_bucket)" \
      -backend-config="dynamodb_table=$(terraform -chdir=../bootstrap output -raw dynamodb_table)"
    terraform apply

## Підключення Django до RDS

`charts/django-app/values.yaml` містить плейсхолдери в секції `secret`. Реальні значення RDS передаються при деплої з Terraform outputs — **не зберігаються в Git**.

Після `terraform apply` в `infrastructure/` отримайте значення:

    cd infrastructure
    DB_ENDPOINT=$(terraform output -show-sensitive -raw db_endpoint)
    DB_NAME=$(terraform output -raw db_name)
    DB_PORT=$(terraform output -raw db_port)
    DB_USER=$(terraform output -show-sensitive -raw db_user)
    DB_PASSWORD=$(terraform output -show-sensitive -raw db_password)

Передайте їх у Helm при встановленні/оновленні Django-чарта:

    helm upgrade --install django-app ./charts/django-app \
      --namespace django --create-namespace \
      --set secret.DB_HOST="$DB_ENDPOINT" \
      --set secret.DB_NAME="$DB_NAME" \
      --set secret.DB_PORT="$DB_PORT" \
      --set secret.DB_USER="$DB_USER" \
      --set secret.DB_PASSWORD="$DB_PASSWORD" \
      --set secret.DJANGO_SECRET_KEY="$(openssl rand -base64 32)"

> **Безпека:** `db_password` має `sensitive = true` в Terraform outputs — `terraform output` без `-show-sensitive` його не покаже. Пароль не потрапляє в Git, логи чи `values.yaml`. Для продакшену рекомендується External Secrets Operator + AWS Secrets Manager / SSM Parameter Store замість ручного `--set`.

### Перевірка підключення

    kubectl exec -it deploy/django-app -n django -- env | grep DB_

    # TCP connectivity до RDS
    kubectl exec -it deploy/django-app -n django -- python -c "
import socket
s = socket.socket(); s.settimeout(5)
try:
    s.connect(('$DB_ENDPOINT', int('$DB_PORT')))
    print('CONNECTED')
except Exception as e:
    print(f'FAILED: {e}')
finally:
    s.close()
"

    # Логи Django на помилки БД
    kubectl logs deploy/django-app -n django --tail=50 | grep -i "database\|postgres\|connection"

Якщо Django Pod не може підключитися:
- перевірте, що RDS Security Group дозволяє трафік від EKS Security Group (див. `modules/rds/shared.tf`, `allowed_security_group_ids`)
- перевірте, що RDS у private subnets і доступна з EKS nodes
- перевірте, що `DB_HOST` — це endpoint без порту (порт окремо в `DB_PORT`)

## Перевірка

    kubectl port-forward svc/jenkins 8080:8080 -n jenkins
    kubectl port-forward svc/argocd-server 8081:80 -n argocd
    kubectl port-forward svc/monitoring-grafana 3000:80 -n monitoring
    kubectl get pods -n django
    kubectl get hpa -n django

Argo CD працює в insecure-режимі (plain HTTP), тому port-forward іде на порт `80`.

## Видалення

    cd platform && terraform destroy
    cd ../infrastructure && terraform destroy

    # Перед destroy bootstrap потрібно очистити S3-бакет зі стейтами:
    # versioning + непорожній бакет не дадуть terraform destroy видалити його.
    BUCKET=$(terraform -chdir=../bootstrap output -raw s3_bucket)

    # 1. Видалити поточні об'єкти
    aws s3 rm "s3://${BUCKET}" --recursive

    # 2. Видалити всі версії об'єктів і delete markers
    aws s3api list-object-versions \
      --bucket "${BUCKET}" \
      --output json \
      --query 'Versions[?VersionId!=null].[Key,VersionId]' \
      --no-paginate 2>/dev/null | \
      jq -r '.[] | @tsv' | \
      while IFS=$'\t' read -r key version; do
        aws s3api delete-object --bucket "${BUCKET}" --key "$key" --version-id "$version"
      done

    aws s3api list-object-versions \
      --bucket "${BUCKET}" \
      --output json \
      --query 'DeleteMarkers[?VersionId!=null].[Key,VersionId]' \
      --no-paginate 2>/dev/null | \
      jq -r '.[] | @tsv' | \
      while IFS=$'\t' read -r key version; do
        aws s3api delete-object --bucket "${BUCKET}" --key "$key" --version-id "$version"
      done

    cd bootstrap && terraform destroy

> **Важливо:** `terraform destroy` в `bootstrap/` видаляє S3-бакет і DynamoDB, що використовуються для стейтів. Після видалення всієї інфраструктури порядок запуску потрібно повторити з `bootstrap/`.
>
> `force_destroy = false` в `bootstrap/main.tf` — усвідомлений вибір: Terraform не видалить бакет з даними автоматично. Очищення виконується вручну командами вище, щоб випадковий `destroy` не знищив state.
>
> Для тестового середовища також увімкнено `skip_final_snapshot = true` і `deletion_protection = false` в RDS — база видаляється без фінального знімка. У продакшені ці значення потрібно змінити.

## Моніторинг і автомасштабування

- Prometheus збирає метрики з Django (`/metrics/` через `django-prometheus`), вузлів і kube-state-metrics
- Grafana dashboard — стандартний kube-prometheus-stack + метрики Django
- HPA `django-app` — CPU target 70%, min 2, max 6 реплік
- ServiceMonitor `django-app-django` (label `release: monitoring`) — виявлення Django Prometheus'ом з kube-prometheus-stack

### Перевірка метрик і HPA

    # metrics-server має віддавати метрики (якщо порожньо/помилка — зачекати 1-2 хв після apply)
    kubectl top nodes
    kubectl top pods -n django

    # HPA бачить поточне навантаження і репліки
    kubectl get hpa -n django
    kubectl describe hpa django-app -n django

    # ServiceMonitor створено і має потрібний label
    kubectl get servicemonitor -n django
    kubectl get servicemonitor django-app-django -n django -o jsonpath='{.metadata.labels.release}'

    # Prometheus бачить Django target (Status → Targets, job=django-app-django)
    kubectl port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090 -n monitoring
    # відкрити http://localhost:9090/targets

Якщо `kubectl top` не працює — перевір под metrics-server у `kube-system`:

    kubectl get pods -n kube-system | grep metrics-server
    kubectl logs -n kube-system deploy/metrics-server --tail=50
