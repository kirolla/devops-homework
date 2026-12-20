output "namespace" {
  value       = kubernetes_namespace.jenkins.metadata[0].name
  description = "Jenkins namespace"
}

output "jenkins_agent_role_arn" {
  value       = aws_iam_role.jenkins_agent.arn
  description = "IAM role ARN for Jenkins agents"
}
