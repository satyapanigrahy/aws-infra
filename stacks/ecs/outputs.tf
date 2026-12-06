output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.employee_service.name
}

output "service_dns_name" {
  description = "How other things in the VPC reach employee-service."
  value       = "employee-service.${aws_service_discovery_private_dns_namespace.this.name}"
}

output "image" {
  value = local.image
}
