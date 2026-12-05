# Домашнее задание: CI/CD с Jenkins, Kaniko, ECR, Helm и Argo CD

## Описание проекта

Проект демонстрирует создание CI/CD и GitOps-процесса для Django-приложения с использованием AWS, Terraform, Jenkins, Docker, Kaniko, Amazon ECR, Kubernetes, Helm и Argo CD.

## Используемые технологии

- Python 3.12
- Django и Gunicorn
- Docker
- Terraform
- Jenkins
- Kaniko
- Amazon ECR
- Kubernetes (Amazon EKS)
- Helm
- Argo CD
- AWS (eu-central-1)

## Структура проекта

- argocd/ — манифест приложения Argo CD.
- bootstrap/ — подготовка Terraform backend.
- charts/django-app/ — Helm chart.
- config/ — настройки Django.
- modules/vpc/ — виртуальная сеть AWS.
- modules/ecr/ — Amazon ECR.
- modules/eks/ — Amazon EKS.
- modules/jenkins/ — Jenkins.
- modules/argo_cd/ — Argo CD.
- modules/s3-backend/ — Terraform backend.
- Dockerfile — сборка Docker-образа.
- Jenkinsfile — CI pipeline.
- main.tf — основная конфигурация Terraform.

## Локальный запуск Django

Создание виртуального окружения:

    python3 -m venv venv
    source venv/bin/activate

Установка зависимостей:

    pip install -r requirements.txt

Проверка Django:

    python manage.py check

Запуск приложения:

    python manage.py runserver

## Сборка Docker-образа

    docker build -t django-app:local .

Запуск контейнера:

    docker run --rm -d --name django-app-test -p 8000:8000 django-app:local

Остановка контейнера:

    docker stop django-app-test

## Проверка Helm chart

    helm lint charts/django-app

Локальный рендеринг Kubernetes-манифестов:

    helm template django charts/django-app

## Проверка Terraform

Форматирование:

    terraform fmt -recursive

Инициализация:

    terraform init

Проверка конфигурации:

    terraform validate
