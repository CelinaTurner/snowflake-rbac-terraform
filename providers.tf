# ---------------------------------------------------------------------------
# Snowflake provider
#
# Authenticates as a dedicated service user with key-pair (JWT) auth, which is
# the recommended method for automation. No secrets are committed: every
# sensitive value is read from a variable that is populated by an environment
# variable (TF_VAR_*) in local use, or from a GitHub Actions secret in CI.
# ---------------------------------------------------------------------------

provider "snowflake" {
  organization_name = var.snowflake_organization_name
  account_name      = var.snowflake_account_name
  user              = var.snowflake_user
  authenticator     = "SNOWFLAKE_JWT"
  private_key       = var.snowflake_private_key

  # SECURITYADMIN can manage roles, users, and grants; SYSADMIN owns the
  # databases and warehouses. The service user is granted both and the
  # role is selected per-resource via provider aliases below.
  role = "SECURITYADMIN"
}

# Alias used for objects that should be owned by SYSADMIN (warehouses,
# databases, schemas) rather than SECURITYADMIN.
provider "snowflake" {
  alias = "sysadmin"

  organization_name = var.snowflake_organization_name
  account_name      = var.snowflake_account_name
  user              = var.snowflake_user
  authenticator     = "SNOWFLAKE_JWT"
  private_key       = var.snowflake_private_key
  role              = "SYSADMIN"
}
