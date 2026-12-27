output "eso-user-access-key" {
  value     = aws_iam_access_key.krypt-eso-user-access-key
  sensitive = true
}

output "backup-user-access-key" {
  value     = aws_iam_access_key.krypt-backup-user-access-key
  sensitive = true
}
