# ---------------------------------------------------------------------------
# Connection variables (no defaults — supplied via TF_VAR_* or CI secrets)
# ---------------------------------------------------------------------------

variable "snowflake_organization_name" {
  description = "Snowflake organization name (SELECT CURRENT_ORGANIZATION_NAME())."
  type        = string
}

variable "snowflake_account_name" {
  description = "Snowflake account name (SELECT CURRENT_ACCOUNT_NAME())."
  type        = string
}

variable "snowflake_user" {
  description = "Service user Terraform authenticates as (e.g. TERRAFORM_SVC)."
  type        = string
}

variable "snowflake_private_key" {
  description = "PEM-encoded RSA private key for the service user (key-pair auth)."
  type        = string
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Naming / environment
# ---------------------------------------------------------------------------

variable "environment" {
  description = "Environment suffix applied to object names (e.g. DEV, PROD)."
  type        = string
  default     = "DEV"

  validation {
    condition     = contains(["DEV", "TEST", "PROD"], upper(var.environment))
    error_message = "environment must be one of DEV, TEST, or PROD."
  }
}

# ---------------------------------------------------------------------------
# Warehouse sizing
#
# Keyed by logical warehouse name. Auto-suspend is aggressive by default to
# control credit spend in a demo/dev account.
# ---------------------------------------------------------------------------

variable "warehouses" {
  description = "Map of warehouses to create, keyed by logical name."
  type = map(object({
    size           = string
    auto_suspend   = number # seconds of inactivity before suspend
    min_cluster    = number
    max_cluster    = number
    initially_suspended = optional(bool, true)
  }))

  default = {
    loading = {
      size         = "XSMALL"
      auto_suspend = 60
      min_cluster  = 1
      max_cluster  = 1
    }
    transforming = {
      size         = "SMALL"
      auto_suspend = 60
      min_cluster  = 1
      max_cluster  = 2
    }
    reporting = {
      size         = "XSMALL"
      auto_suspend = 120
      min_cluster  = 1
      max_cluster  = 2
    }
  }
}

# ---------------------------------------------------------------------------
# Monthly credit quota for the account-level resource monitor
# ---------------------------------------------------------------------------

variable "monthly_credit_quota" {
  description = "Monthly credit quota enforced by the resource monitor."
  type        = number
  default     = 50
}
