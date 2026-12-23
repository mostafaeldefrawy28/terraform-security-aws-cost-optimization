output "bucket_id" {
  description = "Destination bucket ready to accept access logs"
  value       = aws_s3_bucket.main.id
  depends_on  = [aws_s3_bucket_policy.main, aws_s3_bucket_public_access_block.main]
}
