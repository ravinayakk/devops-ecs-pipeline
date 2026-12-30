data "aws_availability_zones" "available" {
    state = "available"
}

module "vpc" {
    source = "terraform-aws-modules/vpc/aws"
    version = "~> 5.0"

    name = "${var.app_name}-vpc"
    cidr = "10.0.0.0/16"

    azs = slice(data.aws_availability_zones.available.names, 0, 2)
    public_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
    private_subnets = ["10.0.11.0/24", "10.0.12.0/24"]

    #skipping nat gateways to save money
    enable_nat_gateway = false
    enable_vpn_gateway = false

    enable_dns_hostnames = true
    enable_dns_support = true
}

resource "aws_security_group" "alb" {
    name = "${var.app_name}-alb-sg"
    description = "Allow HTTP inbound traffic from the internet"
    vpc_id = module.vpc.vpc_id

    ingress {
        description = "HTTP from internet"
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_security_group" "ecs" {
  name        = "${var.app_name}-ecs-sg"
  description = "Allow inbound traffic on port 8080 only from ALB"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "App traffic from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Allow outbound traffic for ECR image pulls and logs"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

