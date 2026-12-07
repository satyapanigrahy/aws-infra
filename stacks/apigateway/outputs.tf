output "invoke_url" {
  description = "Open this in a browser or call it with curl."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "api_id" {
  value = aws_apigatewayv2_api.this.id
}
