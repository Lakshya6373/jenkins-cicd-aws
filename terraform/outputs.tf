output "jenkins_url" {
  value = "kubectl port-forward svc/jenkins -n jenkins 8080:8080 && open http://localhost:8080"
}

output "jenkins_password_command" {
  value = "kubectl exec -n jenkins svc/jenkins -- cat /run/secrets/additional/chart-admin-password"
}

output "jenkins_irsa_role_arn" {
  value = aws_iam_role.jenkins_ecr.arn
}
