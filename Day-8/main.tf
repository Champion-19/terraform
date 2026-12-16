resource "random_string" "backend_suffix" {
  count   = 2
  length  = 6
  special = false
  upper   = false
}

resource "aws_s3_bucket" "backend_test" {
  count  = var.backend_bucket_count
  bucket = "test-backend-${random_string.backend_suffix[count.index].result}"
}

resource "random_string" "uat_suffix" {
  for_each = var.uat_buckets

  length  = 6
  special = false
  upper   = false
}

resource "aws_s3_bucket" "uat" {
  for_each = var.uat_buckets

  bucket = "${each.value.name_part}-${random_string.uat_suffix[each.key].result}"

  tags = {
    Environment = "uat"
    Purpose     = each.value.purpose
  }
}

resource "aws_s3_bucket" "consumer" {
  bucket = "my-consumer-bucket-${random_string.uat_suffix["logs"].result}"

  depends_on = [
    aws_s3_bucket.uat
  ]
}

resource "aws_s3_bucket" "protected" {
  bucket = "my-protected-bucket-${random_string.uat_suffix["backups"].result}"

  lifecycle {
    prevent_destroy = false
  }
}
