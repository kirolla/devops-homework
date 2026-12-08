# CI/CD Pipeline for Django Application (Terraform + Jenkins + Argo CD)

Цей проєкт реалізує повний цикл CI/CD для Django-додатку з використанням:
- **Terraform** (для створення інфраструктури: VPC, EKS, ECR, S3 Backend).
- **Jenkins** (для збору Docker-образу через Kaniko та оновлення Helm-чарту).
- **Argo CD** (для GitOps-синхронізації застосунку в кластері).
- **Helm** (для пакування застосунку).

## Схема CI/CD

    [Розробник] -> Git Push -> [GitHub]
                                   |
                                   v
    [Jenkins] ---> [Kaniko] ---> [Amazon ECR]
        |                            |
        | (оновлює image.tag)        | (образ)
        v                            v
    [GitHub values.yaml] ---> [Argo CD] ---> [Amazon EKS]

## Архітектурне приміщення
У поточній конфігурації Terraform створює і інфраструктуру (VPC, EKS), і встановлює Helm-чарти (Jenkins, Argo CD) за один `terraform apply`. 
Для реального продакшн-середовища рекомендується розділити розгортання на два етапи:
1. Створення VPC, ECR та EKS.
2. Встановлення Jenkins та Argo CD (після готовності кластера).
Це дозволяє уникнути проблем із залежністю Kubernetes Provider від створюваного EKS.

## Структура проєкту

    lesson-8-9/
    ├── bootstrap/               # Окремий Terraform для створення S3 та DynamoDB
    ├── backend.tf               # Налаштування S3 + DynamoDB для стейту
    ├── main.tf                  # Головний файл Terraform
    ├── providers.tf             # Провайдери AWS, Kubernetes, Helm
    ├── variables.tf             # Глобальні змінні
    ├── Jenkinsfile              # Пайплайн для Jenkins
    ├── charts/
    │   └── django-app/          # Helm-чарт для Django
    ├── modules/
    │   ├── vpc/                 # Модуль для VPC
    │   ├── ecr/                 # Модуль для ECR
    │   ├── eks/                 # Модуль для EKS (+ EBS CSI драйвер)
    │   ├── jenkins/             # Модуль для Jenkins (+ JCasC та IRSA)
    │   └── argo_cd/             # Модуль для Argo CD (App-of-Apps)

## Як застосувати Terraform (Розгортання)

> **Примітка щодо ECR URL:** У поточній конфігурації URL ECR (наприклад, `171379772789.dkr.ecr.eu-north-1.amazonaws.com/django-app`) жорстко заданий у `Jenkinsfile` та `values.yaml` для спрощення. У реальному проєкті його слід передавати динамічно з `module.ecr.repository_url` (або через Jenkins credentials/змінні), щоб уникнути проблем при розгортанні в іншому AWS-акаунті.


1. Переконайтеся, що у вас налаштовані AWS-кредити (через aws configure або змінні оточення).
2. **Крок 1: Створення S3 Backend (bootstrap)**
   Перейдіть у папку bootstrap і застосуйте конфігурацію (це створить S3-бакет та DynamoDB для збереження стейту):
       cd bootstrap
       terraform init
       terraform apply -auto-approve
       cd ..
3. **Крок 2: Ініціалізація основного проєкту**
   Поверніться в корінь проєкту і виконайте:
       terraform init
4. Перевірте план створення ресурсів:
       terraform plan
5. Застосуйте конфігурацію (це створить VPC, EKS, ECR, Jenkins та Argo CD):
       terraform apply -auto-approve
   *Примітка: Створення EKS-кластеру займає близько 15-20 хвилин.*

## Як перевірити Jenkins Job

Завдяки налаштуванню **JCasC (Configuration as Code)**, джоба та токен створюються автоматично. Вам не потрібно налаштовувати їх вручну.

1. Отримайте URL Jenkins:
       kubectl get svc -n jenkins jenkins -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
2. Отримайте початковий пароль адміністратора:
       kubectl get secret -n jenkins jenkins -o jsonpath='{.data.jenkins-admin-password}' | base64 -d
3. Увійдіть у Jenkins (логін: admin, пароль з кроку 2).
4. Ви побачите створену джобу **django-app-pipeline**. Вона автоматично зчитує Jenkinsfile з Git.
5. Натисніть **"Build Now"**. Пайплайн збере Docker-образ через Kaniko (використовуючи IRSA для доступу до ECR), запушить його в Amazon ECR та оновить тег у values.yaml у вашому Git-репозиторії.

## Як побачити результат в Argo CD

1. Отримайте URL Argo CD:
       kubectl get svc -n argocd argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
2. Отримайте пароль адміністратора Argo CD:
       kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
3. Увійдіть у веб-інтерфейс Argo CD (логін: admin, пароль з кроку 2).
4. Ви побачите Application **django-app**. 
5. Argo CD налаштований на автоматичну синхронізацію (Auto Sync). Щойно Jenkins оновить тег у Git, Argo CD підхопить зміни (протягом 3 хвилин) і оновить под Django у кластері. Статус має бути **Synced** та **Healthy**.
6. Перевірте доступність застосунку (health-check повертає "OK"):
       kubectl get svc -n django django-app-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
   Відкрийте цю адресу в браузері — ви побачите OK (HTTP 200).

## Видалення інфраструктури (ВАЖЛИВО!)

Щоб уникнути непередбачуваних витрат, обов'язково видаліть усі створені ресурси після перевірки:
    terraform destroy -auto-approve

*Увага: Ця команда видалить EKS, ECR, VPC. Для видалення S3-бакету та DynamoDB (якщо потрібно) перейдіть у папку bootstrap і виконайте terraform destroy.*

## Перевірка перед здачею

Перед відправкою проєкту були виконані наступні перевірки:

### Terraform
- `terraform fmt -recursive` — успішно (код відформатовано).
- `terraform validate` — успішно (`Success! The configuration is valid.`).

### Helm
- `helm lint charts/django-app` — успішно (`1 chart(s) linted, 0 chart(s) failed`).
- `helm template django-app charts/django-app --namespace django` — успішно (манифести згенеровано без помилок).

### Kubernetes (потребує розгорнутої інфраструктури)
Команди `kubectl get nodes`, `kubectl get pods -n jenkins` тощо можуть бути виконані після `terraform apply` та налаштування `kubectl` на створений EKS-кластер.

### GitOps
- `kubectl get applications -n argocd` — перевіряється після розгортання Argo CD та Application.
