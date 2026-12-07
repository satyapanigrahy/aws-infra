# ECS on Fargate for employee-service, found by name through Cloud Map
# (employee-service.<name>.local). No load balancer: it would cost about $16 a month.
# The task runs in a public subnet so it can pull its image without a NAT gateway.

data "aws_caller_identity" "me" {}

data "aws_ssm_parameter" "vpc_id" {
  name = "/${var.name}/network/vpc_id"
}

data "aws_ssm_parameter" "public_subnet_ids" {
  name = "/${var.name}/network/public_subnet_ids"
}

data "aws_vpc" "this" {
  id = data.aws_ssm_parameter.vpc_id.value
}

locals {
  image          = "${data.aws_caller_identity.me.account_id}.dkr.ecr.${var.region}.amazonaws.com/employee-service:${var.image_tag}"
  public_subnets = split(",", data.aws_ssm_parameter.public_subnet_ids.value)
}

resource "aws_ecs_cluster" "this" {
  name = var.name
}

resource "aws_cloudwatch_log_group" "employee_service" {
  name              = "/${var.name}/employee-service"
  retention_in_days = 7
}

# --- Permissions ---------------------------------------------------------------

data "aws_iam_policy_document" "ecs_tasks_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# Lets ECS pull the image and write logs.
resource "aws_iam_role" "execution" {
  name               = "${var.name}-employee-service-execution"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# What the app itself may do. Empty for now; later stacks (database secret, queues)
# attach permissions to it.
resource "aws_iam_role" "task" {
  name               = "${var.name}-employee-service-task"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

# --- Network access ------------------------------------------------------------

resource "aws_security_group" "employee_service" {
  name        = "${var.name}-employee-service"
  description = "employee-service: reachable only from inside the VPC"
  vpc_id      = data.aws_vpc.this.id

  ingress {
    description = "App port, from inside the VPC only"
    from_port   = var.container_port
    to_port     = var.container_port
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.this.cidr_block]
  }

  egress {
    description = "Out to the internet (image pull, AWS APIs)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Service discovery (Cloud Map) ---------------------------------------------

resource "aws_service_discovery_private_dns_namespace" "this" {
  name = "${var.name}.local"
  vpc  = data.aws_vpc.this.id
}

resource "aws_service_discovery_service" "employee_service" {
  name = "employee-service"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.this.id
    # A: other services look the name up. SRV: carries the port, which API Gateway needs.
    dns_records {
      type = "A"
      ttl  = 10
    }
    dns_records {
      type = "SRV"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }

  health_check_custom_config {
    failure_threshold = 1
  }
}

# --- The service ---------------------------------------------------------------

resource "aws_ecs_task_definition" "employee_service" {
  family                   = "${var.name}-employee-service"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([{
    name         = "employee-service"
    image        = local.image
    essential    = true
    portMappings = [{ containerPort = var.container_port, protocol = "tcp" }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.employee_service.name
        awslogs-region        = var.region
        awslogs-stream-prefix = "employee-service"
      }
    }
  }])
}

resource "aws_ecs_service" "employee_service" {
  name            = "employee-service"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.employee_service.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = local.public_subnets
    security_groups  = [aws_security_group.employee_service.id]
    assign_public_ip = true
  }

  service_registries {
    registry_arn   = aws_service_discovery_service.employee_service.arn
    container_name = "employee-service"
    container_port = var.container_port
  }

  # The count is changed by the "run test image" workflow (and later by deploys),
  # so Terraform must not set it back to 0 on the next apply.
  lifecycle {
    ignore_changes = [desired_count]
  }
}

# --- Registry for tak: where everything is ---------------------------------------

resource "aws_ssm_parameter" "cluster_name" {
  name  = "/${var.name}/ecs/cluster_name"
  type  = "String"
  value = aws_ecs_cluster.this.name
}

resource "aws_ssm_parameter" "service_name" {
  name  = "/${var.name}/ecs/employee_service_name"
  type  = "String"
  value = aws_ecs_service.employee_service.name
}

resource "aws_ssm_parameter" "task_role_arn" {
  name  = "/${var.name}/ecs/employee_service_task_role_arn"
  type  = "String"
  value = aws_iam_role.task.arn
}

resource "aws_ssm_parameter" "security_group_id" {
  name  = "/${var.name}/ecs/employee_service_security_group_id"
  type  = "String"
  value = aws_security_group.employee_service.id
}

resource "aws_ssm_parameter" "cloudmap_namespace_id" {
  name  = "/${var.name}/ecs/cloudmap_namespace_id"
  type  = "String"
  value = aws_service_discovery_private_dns_namespace.this.id
}

resource "aws_ssm_parameter" "cloudmap_service_arn" {
  name  = "/${var.name}/ecs/employee_service_cloudmap_arn"
  type  = "String"
  value = aws_service_discovery_service.employee_service.arn
}
