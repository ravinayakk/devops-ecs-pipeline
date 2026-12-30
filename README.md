# DevOps ECS Pipeline

An end-to-end DevOps and DevSecOps pipeline that containerizes a FastAPI application, provisions AWS infrastructure with Terraform, and automates security scanning and deployment via GitHub Actions using keyless OIDC authentication.

## What It Does
* **App:** Runs a containerized FastAPI service (`app/app.py`) exposing `/` and `/health` on port `8080`.
* **Infrastructure as Code (IaC):** Uses Terraform with an S3 remote backend (with versioning and locking) to provision a VPC (`us-east-2`), Application Load Balancer (port `80`), ECS Fargate cluster/service (`x86_64`), ECR repository, IAM roles, and strict security groups.
* **CI/CD & Security Gates:**
  * **On Pull Requests:** Runs **Semgrep** SAST on `app/`, checks Terraform formatting (`fmt -check`), validates syntax, and executes `terraform plan`.
  * **On Merge to `main`:** Builds the Docker image (`linux/amd64`), scans it with **Trivy** (failing on `HIGH`/`CRITICAL` findings), pushes it to ECR tagged with the commit SHA, and deploys the updated task definition to ECS Fargate.
* **Keyless Auth:** Uses **GitHub Actions OIDC** (`sts:AssumeRoleWithWebIdentity`) instead of static AWS access keys.

## Tech Stack
* **Application:** Python, FastAPI, Uvicorn
* **Containerization:** Docker (`linux/amd64`)
* **Infrastructure as Code:** Terraform (AWS provider, S3 remote state)
* **Cloud (AWS `us-east-2`):** ECS Fargate, Application Load Balancer (ALB), ECR, VPC, IAM (OIDC), CloudWatch Logs, S3
* **CI/CD & Security:** GitHub Actions, Semgrep, Trivy

## Cost
* **Total Cost:** **<$5** for building, testing, and running during development.
* **How I kept it cheap:**
  * No NAT Gateway (tasks run in public subnets with `assign_public_ip = true` to pull from ECR and ship logs directly).
  * Single small Fargate task (`256` CPU / `512` MB RAM).
  * Minimal S3 state storage and CloudWatch log volume.
* **I brought it down by:** Emptying the ECR repository and running `terraform -chdir=infra destroy` removes the ALB, ECS service, and VPC to stop ongoing hourly charges.

## Errors & Troubleshooting Log
1. **Inconsistent dependency lock file (`terraform plan`)**
   * **Cause:** `.terraform.lock.hcl` was out of sync with the local `.terraform` directory after a Git reset.
   * **Fix:** Ran `terraform -chdir=infra init` to regenerate and lock the AWS provider version.
2. **504 Gateway Time-out / 503 Service Temporarily Unavailable (ALB)**
   * **Cause:** The ECS service was attached to `devops-app-alb-sg` (which only allowed inbound port `80`) instead of `devops-app-ecs-sg` (allowing port `8080` from the ALB), causing ELB health checks to time out and ECS to kill healthy containers.
   * **Fix:** Updated `network_configuration` in `infra/ecs.tf` to reference `aws_security_group.ecs.id` and ran `terraform apply`.
3. **`Not authorized to perform sts:AssumeRoleWithWebIdentity` (OIDC)**
   * **Cause:** GitHub's immutable OIDC subject claim format (`@ID`) did not match the IAM role's trust policy `sub` condition.
   * **Fix:** Updated the IAM role trust policy to match the repository's exact OIDC subject format.
