terraform {
    required_providers = ">= 1.10"
    required_providers {
        aws = { source = "hashicorp/aws", version = "~> 5.0" }
    }
    backend "s3" {
        bucket = "ravinayak-tfstate"
        key = "devops-ecs-pipeline/terraform.tfstate"
        region = us-east-2
        encrypt = true
        use_lockfile = true
    }
}

provider "aws" {
    region = var.region
}
