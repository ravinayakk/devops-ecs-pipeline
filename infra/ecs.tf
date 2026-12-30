resource "aws_cloudwatch_log_group" "app" {
    name = "/ecs/${var.app_name}"
    retention_in_days = 7
}

resource "aws_iam_role" "ecs_execution" {
    name = "${var.app_name}-ecs-exceution-role"

    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Action = "sts:AssumeRole"
                Effect = "Allow"
                Principal = {
                    Service = "ecs-tasks.amazonaws.com"
                }
            }
        ]
    })
}

resource "aws_iam_role_policy_attachment" "ecs_execution" {
    role = aws_iam_role.ecs_execution.name
    policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_ecs_cluster" "app" {
    name = "${var.app_name}-cluster"
}

resource "aws_ecs_task_definition" "app" {
    family = var.app_name
    requires_compatibilities = ["FARGATE"]
    network_mode = "awsvpc"
    cpu = "256"
    memory = "512"
    execution_role_arn = aws_iam_role.ecs_execution.arn

    runtime_platform {
        operating_system_family = "LINUX"
        cpu_architecture = "X86_64"
    }
    
    container_definitions = jsonencode([
        {
            name = var.app_name
            image = "${aws_ecr_repository.app.repository_url}:v1"
            essential = true
            portMappings = [
                {
                    containerPort = 8080
                    hostPort = 8080
                    protocol = "tcp"
                }
            ]
            logConfiguration = {
                logDriver = "awslogs"
                options = {
                    "awslogs-group" = aws_cloudwatch_log_group.app.name
                    "awslogs-region" = var.region
                    "awslogs-stream-prefix" = "ecs"
                }
            }
        }
    ])
}     

resource "aws_ecs_service" "app" {
    name = "${var.app_name}-service"
    cluster = aws_ecs_cluster.app.id
    task_definition = aws_ecs_task_definition.app.arn
    desired_count = 1
    launch_type = "FARGATE"

    network_configuration {
        subnets = module.vpc.public_subnets
        security_groups = [aws_security_group.ecs.id]
        assign_public_ip = true
    }

    load_balancer {
        target_group_arn = aws_lb_target_group.app.arn
        container_name = var.app_name
        container_port = 8080   
    }

    depends_on = [aws_lb_listener.http]
}
