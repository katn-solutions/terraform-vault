# terraform-vault

Terraform module for provisioning AWS infrastructure to support HashiCorp Vault server deployment.

## Overview

Creates AWS resources for Vault:
- KMS key for auto-unseal (or use existing)
- S3 buckets (data + optional snapshots)
- IAM roles with IRSA for Kubernetes authentication
- Optional CRL rotation role for VPN certificate management
- Optional DNS records

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.1.7, < 2.0.0 |
| aws | >= 5.39.0, < 6.0.0 |
| cloudflare | 4.8.0 |

## Usage

```hcl
module "vault" {
  source = "git::https://github.com/katn-solutions/terraform-vault.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod-cluster"
  environment  = "prod"

  oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"
  oidc_provider_url = "oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"

  create_kms_key           = true
  create_snapshot_bucket   = true
}
```

### With Existing KMS Key

```hcl
module "vault" {
  source = "git::https://github.com/katn-solutions/terraform-vault.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod"
  environment  = "prod"

  oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"
  oidc_provider_url = "oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"

  create_kms_key = false
  kms_key_arn    = "arn:aws:kms:us-west-2:123456789012:key/12345678-1234-1234-1234-123456789012"
}
```

### With CRL Rotation

```hcl
module "vault" {
  source = "git::https://github.com/katn-solutions/terraform-vault.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod"
  environment  = "prod"

  oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"
  oidc_provider_url = "oidc.eks.us-west-2.amazonaws.com/id/EXAMPLE"

  enable_crl_rotation = true
}
```

## Inputs

Key variables:
- `organization`, `cluster_name`, `environment` (required)
- `oidc_provider_arn`, `oidc_provider_url` (required)
- `create_kms_key` (default: true)
- `kms_key_arn` (required if create_kms_key=false)
- `create_snapshot_bucket` (default: true)
- `enable_crl_rotation` (default: false)
- `enable_dns` (default: false)

## Outputs

- `data_bucket_name`, `data_bucket_arn`
- `snapshots_bucket_name`, `snapshots_bucket_arn`
- `kms_key_id`, `kms_key_arn`, `kms_alias_name`
- `iam_role_arn`, `iam_role_name`
- `crl_rotation_role_arn`, `crl_rotation_role_name`

## Kubernetes Integration

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: vault
  namespace: vault
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::123456789012:role/myorg-vault-prod-prod
```

Vault config:
```hcl
seal "awskms" {
  kms_key_id = "alias/myorg-vault-prod"
}

storage "s3" {
  bucket = "myorg-vault-data-prod-prod"
}
```

## Security

- S3 encryption at rest (AES256)
- Public access blocking on all buckets
- KMS key for auto-unseal
- IRSA authentication
- IAM least privilege

## License

Copyright © 2025 KATN Solutions. All rights reserved.
