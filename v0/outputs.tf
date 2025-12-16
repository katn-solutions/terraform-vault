output "data_bucket_name" {
  value       = aws_s3_bucket.data.id
  description = "Name of the Vault data S3 bucket"
}

output "data_bucket_arn" {
  value       = aws_s3_bucket.data.arn
  description = "ARN of the Vault data S3 bucket"
}

output "snapshots_bucket_name" {
  value       = var.create_snapshot_bucket ? aws_s3_bucket.snapshots[0].id : null
  description = "Name of the Vault snapshots S3 bucket"
}

output "snapshots_bucket_arn" {
  value       = var.create_snapshot_bucket ? aws_s3_bucket.snapshots[0].arn : null
  description = "ARN of the Vault snapshots S3 bucket"
}

output "kms_key_id" {
  value       = var.create_kms_key ? aws_kms_key.vault[0].id : null
  description = "ID of the KMS key"
}

output "kms_key_arn" {
  value       = local.kms_key_arn
  description = "ARN of the KMS key"
}

output "kms_alias_name" {
  value       = var.create_kms_key ? aws_kms_alias.vault[0].name : null
  description = "Name of the KMS alias"
}

output "iam_role_arn" {
  value       = aws_iam_role.vault.arn
  description = "ARN of the Vault IAM role for IRSA"
}

output "iam_role_name" {
  value       = aws_iam_role.vault.name
  description = "Name of the Vault IAM role"
}

output "crl_rotation_role_arn" {
  value       = var.enable_crl_rotation ? aws_iam_role.crl_rotation[0].arn : null
  description = "ARN of the CRL rotation IAM role"
}

output "crl_rotation_role_name" {
  value       = var.enable_crl_rotation ? aws_iam_role.crl_rotation[0].name : null
  description = "Name of the CRL rotation IAM role"
}

output "dns_hostname" {
  value       = var.enable_dns ? var.dns_hostname : null
  description = "DNS hostname for Vault (if enabled)"
}
