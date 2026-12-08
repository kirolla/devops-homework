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
    │   ├── s3-backend/          # Модуль для S3 та DynamoDB
    │   ├── vpc/                 # Модуль для VPC
    │   ├── ecr/                 # Модуль для ECR
    │   ├── eks/                 # Модуль для EKS (+ EBS CSI драйвер)
    │   ├── jenkins/             # Модуль для Jenkins (+ JCasC та IRSA)
    │   └── argo_cd/             # Модуль для Argo CD (App-of-Apps)

## Як застосувати Terraform (Розгортання)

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
5. Натисніть **"Build Now"**. Пайплайн збере Docker-образ через Kaniko, запушить його в Amazon ECR та оновить тег у values.yaml у вашому Git-репозиторії.

## Як побачити результат в Argo CD

1. Отримайте URL Argo CD:
       kubectl get svc -n argocd argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
2. Отримайте пароль адміністратора Argo CD:
       kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
3. Увійдіть у веб-інтерфейс Argo CD (логін: admin, пароль з кроку 2).
4. Ви побачите Application **django-app**. 
5. Argo CD налаштований на автоматичну синхронізацію (Auto Sync). Щойно Jenkins оновить тег у Git, Argo CD підхопить зміни (протягом 3 хвилин) і оновить под Django у кластері. Статус має бути **Synced** та **Healthy**.
6. Перевірте доступність застосунку:
       kubectl get svc -n django django-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
   Відкрийте цю адресу в браузері — ви побачите OK (HTTP 200).

## Видалення інфраструктури (ВАЖЛИВО!)

Щоб уникнути непередбачуваних витрат, обов'язково видаліть усі створені ресурси після перевірки:
    terraform destroy -auto-approve

*Увага: Ця команда видалить EKS, ECR, VPC. Для видалення S3-бакету та DynamoDB (якщо потрібно) перейдіть у папку bootstrap і виконайте terraform destroy.*
