resource "aws_ecr_repository" "app" {
    name = var.app_name
    image_tag_mutability = "immutable"

    image_scanning_configuration {
        scan_on_push = true
    }
}