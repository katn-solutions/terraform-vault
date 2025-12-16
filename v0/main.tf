# Local variables
locals {
  data_bucket_name      = "${var.organization}-vault-data-${var.cluster_name}-${var.environment}"
  snapshots_bucket_name = "${var.organization}-vault-snapshots-${var.cluster_name}-${var.environment}"
  iam_role_name         = "${var.organization}-vault-${var.cluster_name}-${var.environment}"
  kms_key_arn           = var.create_kms_key ? aws_kms_key.vault[0].arn : var.kms_key_arn

  # Combine primary service account with additional ones
  all_service_accounts = concat(
    [{
      namespace = var.service_account_namespace
      name      = var.service_account_name
    }],
    var.additional_service_accounts
  )

  common_tags = merge(
    {
      Organization = var.organization
      Cluster      = var.cluster_name
      Environment  = var.environment
      Service      = "vault"
    },
    var.tags
  )
}

# KMS Key for Vault auto-unseal
resource "aws_kms_key" "vault" {
  count                   = var.create_kms_key ? 1 : 0
  description             = "KMS key for Vault auto-unseal and encryption in ${var.cluster_name}"
  deletion_window_in_days = var.kms_key_deletion_window
  tags                    = merge(local.common_tags, { KeyPurpose = "vault-auto-unseal" })
}

# KMS Alias
resource "aws_kms_alias" "vault" {
  count         = var.create_kms_key ? 1 : 0
  name          = "alias/${var.organization}-vault-${var.cluster_name}"
  target_key_id = aws_kms_key.vault[0].id
}

# S3 Bucket - Vault Data
resource "aws_s3_bucket" "data" {
  bucket = local.data_bucket_name
  tags   = merge(local.common_tags, { BucketType = "vault-data" })
}

# S3 Bucket - Snapshots
resource "aws_s3_bucket" "snapshots" {
  count  = var.create_snapshot_bucket ? 1 : 0
  bucket = local.snapshots_bucket_name
  tags   = merge(local.common_tags, { BucketType = "vault-snapshots" })
}

# S3 Bucket Encryption - Data
resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  count  = var.enable_encryption ? 1 : 0
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 Bucket Encryption - Snapshots
resource "aws_s3_bucket_server_side_encryption_configuration" "snapshots" {
  count  = var.enable_encryption && var.create_snapshot_bucket ? 1 : 0
  bucket = aws_s3_bucket.snapshots[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 Bucket Public Access Block - Data
resource "aws_s3_bucket_public_access_block" "data" {
  bucket = aws_s3_bucket.data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 Bucket Public Access Block - Snapshots
resource "aws_s3_bucket_public_access_block" "snapshots" {
  count  = var.create_snapshot_bucket ? 1 : 0
  bucket = aws_s3_bucket.snapshots[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# IAM Role for Vault (with IRSA)
resource "aws_iam_role" "vault" {
  name = local.iam_role_name
  tags = local.common_tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      for sa in local.all_service_accounts : {
        Effect = "Allow"
        Principal = {
          Federated = var.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.oidc_provider_url}:sub" = "system:serviceaccount:${sa.namespace}:${sa.name}"
            "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

# IAM Policy for S3 Access
resource "aws_iam_policy" "vault_s3" {
  name = "${local.iam_role_name}-s3-policy"
  tags = local.common_tags

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:PutObject",
          "s3:CreateBucket",
          "s3:DeleteBucket"
        ]
        Resource = concat(
          [
            aws_s3_bucket.data.arn,
            "${aws_s3_bucket.data.arn}/*"
          ],
          var.create_snapshot_bucket ? [
            aws_s3_bucket.snapshots[0].arn,
            "${aws_s3_bucket.snapshots[0].arn}/*"
          ] : []
        )
      }
    ]
  })
}

# IAM Policy for KMS Access
resource "aws_iam_policy" "vault_kms" {
  name = "${local.iam_role_name}-kms-policy"
  tags = local.common_tags

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = [local.kms_key_arn]
      }
    ]
  })
}

# Attach S3 Policy to Vault Role
resource "aws_iam_role_policy_attachment" "vault_s3" {
  policy_arn = aws_iam_policy.vault_s3.arn
  role       = aws_iam_role.vault.name
}

# Attach KMS Policy to Vault Role
resource "aws_iam_role_policy_attachment" "vault_kms" {
  policy_arn = aws_iam_policy.vault_kms.arn
  role       = aws_iam_role.vault.name
}

# IAM Role for CRL Rotation (Optional)
resource "aws_iam_role" "crl_rotation" {
  count = var.enable_crl_rotation ? 1 : 0
  name  = "${local.iam_role_name}-crl-rotate"
  tags  = merge(local.common_tags, { Purpose = "crl-rotation" })

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = var.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.oidc_provider_url}:sub" = "system:serviceaccount:${var.crl_rotation_service_account_namespace}:${var.crl_rotation_service_account_name}"
            "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

# IAM Policy for CRL Rotation
resource "aws_iam_policy" "crl_rotation" {
  count = var.enable_crl_rotation ? 1 : 0
  name  = "${local.iam_role_name}-crl-rotate-policy"
  tags  = merge(local.common_tags, { Purpose = "crl-rotation" })

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCRLRotation"
        Effect = "Allow"
        Action = [
          "ec2:ImportClientVpnClientCertificateRevocationList"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach CRL Rotation Policy
resource "aws_iam_role_policy_attachment" "crl_rotation" {
  count      = var.enable_crl_rotation ? 1 : 0
  policy_arn = aws_iam_policy.crl_rotation[0].arn
  role       = aws_iam_role.crl_rotation[0].name
}

# DNS - Cloudflare
resource "cloudflare_record" "vault" {
  count   = var.enable_dns && var.dns_provider == "cloudflare" ? 1 : 0
  zone_id = var.dns_zone_id
  type    = "CNAME"
  name    = var.dns_hostname
  value   = var.dns_target
  proxied = false
  ttl     = 60
}

# DNS - Route53
resource "aws_route53_record" "vault" {
  count   = var.enable_dns && var.dns_provider == "route53" ? 1 : 0
  zone_id = var.dns_zone_id
  name    = var.dns_hostname
  type    = "CNAME"
  ttl     = 60
  records = [var.dns_target]
}
