output "repository_url" {
  value = aws_ecr_repository.django_app.repository_url
}

output "repository_name" {
  value = aws_ecr_repository.django_app.name
}
