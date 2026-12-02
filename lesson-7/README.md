# Lesson 7 — Django on EKS with Helm

## Overview

This project deploys a Django application to AWS EKS using Terraform and Helm.

Components:
- VPC — 3 public + 3 private subnets, NAT Gateway, Internet Gateway
- ECR — repository for Django Docker image
- EKS — Kubernetes cluster (2 x t3.small nodes)
- Helm chart — Deployment, Service (LoadBalancer), ConfigMap, HPA

## Prerequisites

- AWS CLI configured (aws configure)
- Terraform >= 1.5
- Docker with buildx
- Helm >= 3
- kubectl

## 1. Infrastructure (Terraform)

cd lesson-7
terraform init
terraform plan
terraform apply

Outputs:
- ecr_repository_url
- eks_cluster_name
- eks_cluster_endpoint
- vpc_id
- private_subnet_ids

## 2. Configure kubectl

aws eks update-kubeconfig --name django-eks-cluster --region eu-north-1
kubectl get nodes

## 3. Build and push Docker image to ECR

From the Django project directory (devops-homework_3):

aws ecr get-login-password --region eu-north-1 | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.eu-north-1.amazonaws.com

Build for linux/amd64 (EKS nodes are x86_64):

docker buildx build --platform linux/amd64 -t django-app:amd64 .

docker tag django-app:amd64 <ACCOUNT_ID>.dkr.ecr.eu-north-1.amazonaws.com/django-app:latest

docker push <ACCOUNT_ID>.dkr.ecr.eu-north-1.amazonaws.com/django-app:latest

## 4. Install metrics-server (for HPA)

kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

kubectl top nodes

## 5. Deploy Helm chart

helm upgrade --install django-release ./charts/django-app \
  --set image.repository="$(terraform output -raw ecr_repository_url)" \
  --set secret.POSTGRES_PASSWORD="<your-db-password>"

Upgrade after changes:

helm upgrade django-release ./charts/django-app

kubectl rollout restart deployment/django-release-django

## 6. Verify

kubectl get pods
kubectl get svc django-release-service
kubectl get hpa
kubectl get configmap django-release-config

Check the app:

curl -I http://<EXTERNAL-IP>
Expected: HTTP/1.1 200 OK

HPA test:

kubectl run -it --rm load-generator --image=busybox --restart=Never -- sh -c "while true; do wget -q -O- http://django-release-service; done"

kubectl get hpa -w
REPLICAS grows up to 6 at CPU > 70%

## Project structure

lesson-7/
  main.tf
  backend.tf
  outputs.tf
  modules/
    ecr/
    eks/
    vpc/
    s3-backend/
  charts/
    django-app/
      Chart.yaml
      values.yaml
      templates/
        deployment.yaml
        service.yaml
        configmap.yaml
        secret.yaml
        hpa.yaml
### Примітка щодо використання VPC

У попередньому домашньому завданні (ДЗ5) було створено VPC з конфігурацією, яка використовувалася для розгортання інфраструктури.

Оскільки після завершення ДЗ5 попередню VPC було видалено, у межах ДЗ7 було створено нову VPC через Terraform.

## Security note

Database password (`POSTGRES_PASSWORD`) is stored in a Kubernetes Secret
(`django-release-secret`), not in the ConfigMap. Other non-sensitive settings
are stored in the ConfigMap and injected via `envFrom`.

### VPC configuration details (recreated from Lesson 5)

- VPC CIDR: 10.0.0.0/16
- Public subnets: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24 (eu-north-1a, 1b, 1c)
- Private subnets: 10.0.4.0/24, 10.0.5.0/24, 10.0.6.0/24 (eu-north-1a, 1b, 1c)
- NAT Gateway + Internet Gateway
- Route tables for public/private subnets

### Deployment with dynamic ECR URL and Secret

To avoid storing the database password and ECR URL in Git, pass them at install/upgrade time:

helm upgrade --install django-release ./charts/django-app \
  --set image.repository="$(terraform output -raw ecr_repository_url)" \
  --set secret.POSTGRES_PASSWORD="<your-db-password>"

## Verification output

kubectl get pods:

NAME                                    READY   STATUS    RESTARTS   AGE
django-release-django-5b8659845-fn57w   1/1     Running   0          10m
django-release-django-5b8659845-hn8n4   1/1     Running   0          10m

kubectl get svc django-release-service:

NAME                     TYPE           CLUSTER-IP       EXTERNAL-IP                                                               PORT(S)
django-release-service   LoadBalancer   172.20.202.213   a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com   80:30841/TCP

kubectl get hpa:

NAME                 REFERENCE                          TARGETS       MINPODS   MAXPODS   REPLICAS
django-release-hpa   Deployment/django-release-django   cpu: 1%/70%   2         6         2

HTTP check:

curl -I http://a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com
HTTP/1.1 200 OK

## Verification output

kubectl get pods:

NAME                                    READY   STATUS    RESTARTS   AGE
django-release-django-5b8659845-fn57w   1/1     Running   0          10m
django-release-django-5b8659845-hn8n4   1/1     Running   0          10m

kubectl get svc django-release-service:

NAME                     TYPE           CLUSTER-IP       EXTERNAL-IP                                                               PORT(S)
django-release-service   LoadBalancer   172.20.202.213   a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com   80:30841/TCP

kubectl get hpa:

NAME                 REFERENCE                          TARGETS       MINPODS   MAXPODS   REPLICAS
django-release-hpa   Deployment/django-release-django   cpu: 1%/70%   2         6         2

HTTP check:

curl -I http://a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com
HTTP/1.1 200 OK

## Verification output

kubectl get pods:

NAME                                    READY   STATUS    RESTARTS   AGE
django-release-django-5b8659845-fn57w   1/1     Running   0          10m
django-release-django-5b8659845-hn8n4   1/1     Running   0          10m

kubectl get svc django-release-service:

NAME                     TYPE           CLUSTER-IP       EXTERNAL-IP                                                               PORT(S)
django-release-service   LoadBalancer   172.20.202.213   a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com   80:30841/TCP

kubectl get hpa:

NAME                 REFERENCE                          TARGETS       MINPODS   MAXPODS   REPLICAS
django-release-hpa   Deployment/django-release-django   cpu: 1%/70%   2         6         2

HTTP check:

curl -I http://a2628a27465114ac881413f0869e632d-619764818.eu-north-1.elb.amazonaws.com
HTTP/1.1 200 OK
