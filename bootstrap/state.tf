resource "aws_s3_bucket" "s3" {
  # checkov:skip=CKV_AWS_145:already encrypted with AES256
  # checkov:skip=CKV2_AWS_62:event notifications not needed
  # checkov:skip=CKV2_AWS_61:state files are small, versioning is enough
  # checkov:skip=CKV_AWS_144:replication not needed, cost
  # checkov:skip=CKV_AWS_18:access logs not needed, cost
  bucket = var.bucket_name

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = var.bucket_name
  }
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.s3.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "config" {
  bucket = aws_s3_bucket.s3.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "access" {
  bucket = aws_s3_bucket.s3.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
