# ❌ INSECURE: Public S3 Bucket
# This configuration is intentionally insecure to demonstrate security scanning

resource "aws_s3_bucket" "insecure_public_bucket" {
  bucket = "my-insecure-public-bucket-${data.aws_caller_identity.current.account_id}"

  # ❌ No encryption configuration
  # ❌ No versioning enabled
  # ❌ No public access block

  tags = {
    Name = "insecure-bucket"
  }
}

# Checkov will flag these issues:
# CKV_AWS_54: S3 Bucket has public ACLs
# CKV_AWS_55: S3 Bucket default encryption not enabled
# CKV_AWS_21: S3 Bucket does not have versioning enabled

# Fix: See ../fixed-examples/secure-s3-bucket.tf
