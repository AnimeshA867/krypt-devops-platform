resource "aws_s3_bucket" "krypt-pg-backups" {
  bucket = "krypt-pg-backups"

}

resource "aws_s3_bucket_versioning" "krypt-pg-backups-versioning" {
  bucket = aws_s3_bucket.krypt-pg-backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "krypt-pg-backups-block-public-access" {
  bucket                  = aws_s3_bucket.krypt-pg-backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "krypt-pg-backups-lifecycle" {
  bucket = aws_s3_bucket.krypt-pg-backups.id

  rule {
    id     = "Expire old backups"
    status = "Enabled"
    filter {}
    expiration {
      days = 7
    }
  }
}
