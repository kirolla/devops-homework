output "jenkins_namespace" {
  value = kubernetes_namespace.jenkins.metadata[0].name
}

output "jenkins_agent_role_arn" {
  value = aws_iam_role.jenkins_agent.arn
}
