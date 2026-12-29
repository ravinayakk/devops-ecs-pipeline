variable "region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-east-2"
}

variable "app_name" {
  description = "Base name used for AWS resources"
  type        = string
  default     = "devops-app"
}
