variable "organization" {
  type        = string
  description = "Organization name for resource naming"
}

variable "cluster_name" {
  type        = string
  description = "Name of the Kubernetes cluster"
}

variable "environment" {
  type        = string
  description = "Environment (dev/staging/prod)"
}

variable "create_kms_key" {
  type        = bool
  description = "Create KMS key for Vault auto-unseal"
  default     = true
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of existing KMS key (required if create_kms_key=false)"
  default     = ""
}

variable "kms_key_deletion_window" {
  type        = number
  description = "KMS key deletion window in days"
  default     = 30
  validation {
    condition     = var.kms_key_deletion_window >= 7 && var.kms_key_deletion_window <= 30
    error_message = "KMS key deletion window must be between 7 and 30 days"
  }
}

variable "create_snapshot_bucket" {
  type        = bool
  description = "Create snapshot bucket for Vault backups"
  default     = true
}

variable "oidc_provider_arn" {
  type        = string
  description = "ARN of the EKS OIDC provider"
}

variable "oidc_provider_url" {
  type        = string
  description = "URL of the EKS OIDC provider (without https://)"
}

variable "service_account_namespace" {
  type        = string
  description = "Kubernetes namespace for Vault service account"
  default     = "vault"
}

variable "service_account_name" {
  type        = string
  description = "Kubernetes service account name for Vault"
  default     = "vault"
}

variable "additional_service_accounts" {
  type = list(object({
    namespace = string
    name      = string
  }))
  description = "Additional service accounts for the IAM role"
  default     = []
}

variable "enable_crl_rotation" {
  type        = bool
  description = "Enable CRL rotation role for VPN certificate revocation"
  default     = false
}

variable "crl_rotation_service_account_namespace" {
  type        = string
  description = "Kubernetes namespace for CRL rotation service account"
  default     = "vault"
}

variable "crl_rotation_service_account_name" {
  type        = string
  description = "Kubernetes service account name for CRL rotation"
  default     = "crl-rotate"
}

variable "enable_encryption" {
  type        = bool
  description = "Enable S3 bucket encryption"
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Additional tags for resources"
  default     = {}
}

variable "enable_dns" {
  type        = bool
  description = "Enable DNS record creation"
  default     = false
}

variable "dns_hostname" {
  type        = string
  description = "DNS hostname for Vault (required if enable_dns=true)"
  default     = ""
}

variable "dns_target" {
  type        = string
  description = "DNS target (load balancer DNS name or other CNAME target)"
  default     = ""
}

variable "dns_provider" {
  type        = string
  description = "DNS provider to use (cloudflare or route53)"
  default     = "cloudflare"
  validation {
    condition     = contains(["cloudflare", "route53"], var.dns_provider)
    error_message = "dns_provider must be either 'cloudflare' or 'route53'"
  }
}

variable "dns_zone_id" {
  type        = string
  description = "DNS Zone ID (Cloudflare Zone ID or Route53 Hosted Zone ID)"
  default     = ""
}
