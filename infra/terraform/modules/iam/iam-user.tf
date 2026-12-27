resource "aws_iam_user" "krypt-backup-user" {
  name = "${var.project}-${var.environment}-backup"
}
resource "aws_iam_user" "krypt-eso-user" {
  name = "${var.project}-${var.environment}-eso"
}

resource "aws_iam_user_policy_attachment" "krypt-eso-user-policy-attachment" {
  user       = aws_iam_user.krypt-eso-user.name
  policy_arn = aws_iam_policy.eso-reader.arn
}

resource "aws_iam_user_policy_attachment" "krypt-backup-user-policy-attachment" {
  user       = aws_iam_user.krypt-backup-user.name
  policy_arn = aws_iam_policy.backup-writer.arn
}

resource "aws_iam_access_key" "krypt-backup-user-access-key" {
  user = aws_iam_user.krypt-backup-user.name
}

resource "aws_iam_access_key" "krypt-eso-user-access-key" {
  user = aws_iam_user.krypt-eso-user.name
}
