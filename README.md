# Final DevOps Project — Django on AWS EKS

Проект развёртывает Django-приложение в AWS EKS с полным CI/CD-циклом: Jenkins собирает образ через Kaniko и пушит в ECR, обновляет тег в `charts/django-app/values.yaml`, Argo CD синхронизирует кластер с Git, Prometheus и Grafana собирают метрики, HPA масштабирует поды по CPU.

## Архитектура

Инфраструктура разделена на три независимых корня Terraform:

| Корень | Что создаёт | Порядок применения |
|---|---|---|
| `bootstrap/` | S3-бакет и DynamoDB для Terraform state | 1-й |
| `infrastructure/` | VPC, ECR, EKS, RDS/Aurora | 2-й |
| `platform/` | Jenkins, Argo CD, Monitoring (Helm) | 3-й |

Каждый корень имеет свой `backend.tf` с отдельным ключом в S3.

## Модули

Все Terraform-модули лежат в корневой папке `modules/` и используются из трёх стеков:

- `modules/vpc` — VPC, подсети, Internet Gateway, NAT (используется в `infrastructure/`)
- `modules/ecr` — ECR-репозиторий (используется в `infrastructure/`)
- `modules/eks` — EKS-кластер, node group, OIDC, EBS CSI driver (используется в `infrastructure/`)
- `modules/rds` — RDS PostgreSQL / Aurora (используется в `infrastructure/`)
- `modules/jenkins` — Jenkins (Helm) (используется в `platform/`)
- `modules/argo_cd` — Argo CD (Helm) + Helm-чарт для Application и Repository (используется в `platform/`)
- `modules/monitoring` — kube-prometheus-stack + metrics-server (используется в `platform/`)
- `modules/s3-backend` — S3 + DynamoDB для стейтов. **Не используется в текущей конфигурации**: `bootstrap/main.tf` создаёт бакет и таблицу напрямую. Модуль оставлен для справки и возможного рефакторинга `bootstrap/`.

## CI/CD

1. Jenkins Job `django-app` использует Pipeline из `Django/Jenkinsfile`:
   - checkout SCM
   - аутентификация в ECR
   - сборка образа Kaniko из `Django/Dockerfile`, push в ECR под тегом `BUILD_NUMBER`
   - обновление `charts/django-app/values.yaml` и push в `final-project`
2. Argo CD автоматически синхронизирует `charts/django-app` с кластером (Automated, Prune, SelfHeal)
3. Deployment `django-app` в namespace `django` обновляется с новым образом

## Развёртывание

> **Перед `terraform apply` в `infrastructure/`** укажите свой IP в `terraform.tfvars`:
> ```
> eks_public_access_cidr = "<ваш IP>/32"
> ```
> Дефолт `127.0.0.1/32` безопасен, но делает EKS API недоступным с вашей машины.
> Узнать IP: `curl -s https://checkip.amazonaws.com`

    # 1. Bootstrap: создаёт S3 bucket и DynamoDB для state
    cd bootstrap
    terraform init
    terraform apply

    # 2. Infrastructure: backend подключается к созданному bucket
    cd ../infrastructure
    terraform init \
      -backend-config="bucket=$(terraform -chdir=../bootstrap output -raw s3_bucket)" \
      -backend-config="dynamodb_table=$(terraform -chdir=../bootstrap output -raw dynamodb_table)"
    terraform apply

    # 3. Platform: тот же bucket, другой key
    cd ../platform
    terraform init \
      -backend-config="bucket=$(terraform -chdir=../bootstrap output -raw s3_bucket)" \
      -backend-config="dynamodb_table=$(terraform -chdir=../bootstrap output -raw dynamodb_table)"
    terraform apply

## Проверка

    kubectl port-forward svc/jenkins 8080:8080 -n jenkins
    kubectl port-forward svc/argocd-server 8081:80 -n argocd
    kubectl port-forward svc/monitoring-grafana 3000:80 -n monitoring
    kubectl get pods -n django
    kubectl get hpa -n django

Argo CD работает в insecure-режиме (plain HTTP), поэтому port-forward идёт на порт `80`.

## Удаление

    cd platform && terraform destroy
    cd ../infrastructure && terraform destroy

    # Перед destroy bootstrap нужно очистить S3-бакет со стейтами:
    # versioning + непустой бакет не дадут terraform destroy удалить его.
    BUCKET=$(terraform -chdir=../bootstrap output -raw s3_bucket)

    # 1. Удалить текущие объекты
    aws s3 rm "s3://${BUCKET}" --recursive

    # 2. Удалить все версии объектов и delete markers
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

> **Важно:** `terraform destroy` в `bootstrap/` удаляет S3-бакет и DynamoDB, используемые для стейтов. После удаления всей инфраструктуры порядок запуска нужно повторить с `bootstrap/`.
>
> `force_destroy = false` в `bootstrap/main.tf` — осознанный выбор: Terraform не удалит бакет с данными автоматически. Очистка выполняется вручную командами выше, чтобы случайный `destroy` не уничтожил state.
>
> Для тестовой среды также включены `skip_final_snapshot = true` и `deletion_protection = false` в RDS — база удаляется без финального снимка. В продакшене эти значения нужно поменять.

## Мониторинг и автомасштабирование

- Prometheus собирает метрики с Django (`/metrics/` через `django-prometheus`), узлов и kube-state-metrics
- Grafana dashboard — стандартный kube-prometheus-stack + метрики Django
- HPA `django-app` — CPU target 70%, min 2, max 6 реплик
- ServiceMonitor `django-app-django` (label `release: monitoring`) — обнаружение Django Prometheus'ом из kube-prometheus-stack

### Проверка метрик и HPA

    # metrics-server должен отдавать метрики (если пусто/ошибка — подождать 1-2 мин после apply)
    kubectl top nodes
    kubectl top pods -n django

    # HPA видит текущую загрузку и реплики
    kubectl get hpa -n django
    kubectl describe hpa django-app -n django

    # ServiceMonitor создан и имеет нужный label
    kubectl get servicemonitor -n django
    kubectl get servicemonitor django-app-django -n django -o jsonpath='{.metadata.labels.release}'

    # Prometheus видит Django target (Status → Targets, job=django-app-django)
    kubectl port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090 -n monitoring
    # открыть http://localhost:9090/targets

Если `kubectl top` не работает — проверь под metrics-server в `kube-system`:

    kubectl get pods -n kube-system | grep metrics-server
    kubectl logs -n kube-system deploy/metrics-server --tail=50
