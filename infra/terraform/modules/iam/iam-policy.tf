data "aws_iam_policy_document" "eso-reader" {
  statement {
    sid = "AllowSecretsManagerRead"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ]
    resources = [
      var.postgres-secret_arn,
      var.rabbitmq-secret_arn,
      var.redis-secret_arn,
      var.jwt-secret_arn
    ]
  }
}

resource "aws_iam_policy" "eso-reader" {
  name        = "${var.project}-${var.environment}-eso-reader"
  description = "IAM policy for ${var.project} in ${var.environment} environment to read secrets from AWS Secrets Manager"
  policy      = data.aws_iam_policy_document.eso-reader.json
}

data "aws_iam_policy_document" "backup-writer" {
  statement {
    sid = "AllowS3ReadWrite"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
    ]
    resources = [
      "${var.krypt-pg-backups_arn}/${var.environment}/*",
    ]
  }
  statement {
    sid     = "AllowS3ListObject"
    actions = ["s3:ListBucket"]
    resources = [
      var.krypt-pg-backups_arn,
    ]
  }
}

resource "aws_iam_policy" "backup-writer" {
  name        = "${var.project}-${var.environment}-backup-writer"
  description = "IAM policy for ${var.project} in ${var.environment} environment to write backups to S3"
  policy      = data.aws_iam_policy_document.backup-writer.json
}
