data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "main" {
  #checkov:skip=CKV2_AWS_62:Terminal access-log bucket has no event-processing consumer.
  #checkov:skip=CKV_AWS_144:Single-region lab avoids replication storage and transfer charges.
  #checkov:skip=CKV_AWS_18:Terminal log destination avoids recursive access logging; app and Config source buckets log here.
  #checkov:skip=CKV_AWS_145:S3 server access log destinations require SSE-S3 for reliable delivery.
  bucket = var.bucket_name
  tags   = var.tags
}

resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "main" {
  bucket = aws_s3_bucket.main.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "main" {
  bucket = aws_s3_bucket.main.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      for prefix, source in var.source_buckets : {
        Effect    = "Allow"
        Principal = { Service = "logging.s3.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.main.arn}/${prefix}/*"
        Condition = {
          ArnLike      = { "aws:SourceArn" = "arn:aws:s3:::${source}" }
          StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id }
        }
      }
    ]
  })
}

resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id
  rule {
    id     = "retain-access-logs-one-year"
    status = "Enabled"
    filter {}
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
    expiration {
      days = 365
    }
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
  depends_on = [aws_s3_bucket_versioning.main]
}
