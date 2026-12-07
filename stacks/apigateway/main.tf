# The front door: an HTTP API in front of employee-service. A request from the
# internet goes API Gateway -> VPC link -> Cloud Map (finds the running copies)
# -> the container in the VPC. No load balancer.
#
# NO LOGIN YET: anyone who knows the address can call it. A total request limit
# keeps accidents cheap. Add a JWT check (Okta or Cognito) before real data.

data "aws_ssm_parameter" "vpc_id" {
  name = "/${var.name}/network/vpc_id"
}

data "aws_ssm_parameter" "private_subnet_ids" {
  name = "/${var.name}/network/private_subnet_ids"
}

data "aws_ssm_parameter" "cloudmap_service_arn" {
  name = "/${var.name}/ecs/employee_service_cloudmap_arn"
}

# The network cards the VPC link puts inside the VPC. Outbound only; the
# employee-service group already accepts the app port from anywhere in the VPC.
resource "aws_security_group" "vpc_link" {
  name        = "${var.name}-api-vpc-link"
  description = "API Gateway VPC link: outbound only"
  vpc_id      = data.aws_ssm_parameter.vpc_id.value

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_apigatewayv2_vpc_link" "this" {
  name               = "${var.name}-employee-service"
  security_group_ids = [aws_security_group.vpc_link.id]
  subnet_ids         = split(",", data.aws_ssm_parameter.private_subnet_ids.value)
}

resource "aws_apigatewayv2_api" "this" {
  name          = "${var.name}-employee-service"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "employee_service" {
  api_id             = aws_apigatewayv2_api.this.id
  integration_type   = "HTTP_PROXY"
  integration_method = "ANY"
  integration_uri    = data.aws_ssm_parameter.cloudmap_service_arn.value
  connection_type    = "VPC_LINK"
  connection_id      = aws_apigatewayv2_vpc_link.this.id
}

# Every path and method goes to employee-service.
resource "aws_apigatewayv2_route" "all" {
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.employee_service.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_rate_limit  = var.throttle_rate
    throttling_burst_limit = var.throttle_burst
  }
}

# --- Registry for tak: where everything is ---------------------------------------

resource "aws_ssm_parameter" "api_id" {
  name  = "/${var.name}/apigateway/api_id"
  type  = "String"
  value = aws_apigatewayv2_api.this.id
}

resource "aws_ssm_parameter" "invoke_url" {
  name  = "/${var.name}/apigateway/invoke_url"
  type  = "String"
  value = aws_apigatewayv2_api.this.api_endpoint
}
