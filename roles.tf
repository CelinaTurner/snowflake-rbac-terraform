# ---------------------------------------------------------------------------
# RBAC role model
#
# This follows the widely-recommended Snowflake pattern of separating:
#
#   ACCESS ROLES     — bound to a specific object + privilege level
#                      (e.g. "read analytics", "write raw"). Never granted
#                      directly to users.
#
#   FUNCTIONAL ROLES  — map to a job function (loader, transformer, analyst).
#                      Granted to users. Built by inheriting the access roles
#                      they need, so a person's effective access is the union
#                      of the access roles their functional role inherits.
#
# Effective hierarchy:
#
#   USER -> FUNCTIONAL ROLE -> ACCESS ROLE(S) -> object privileges
#                                   ^
#                       all functional roles roll up to SYSADMIN
#
# Adding a new person = grant them a functional role. Changing what a job
# function can touch = adjust which access roles that functional role inherits.
# Object permissions live in grants.tf.
# ---------------------------------------------------------------------------

# --- Access roles (object/privilege bound) --------------------------------

locals {
  access_roles = [
    "RAW_READ",
    "RAW_WRITE",
    "ANALYTICS_READ",
    "ANALYTICS_WRITE",
  ]

  functional_roles = [
    "LOADER",      # ingests source data into RAW
    "TRANSFORMER", # reads RAW, builds models in ANALYTICS
    "ANALYST",     # reads ANALYTICS for BI / ad-hoc
  ]
}

resource "snowflake_account_role" "access" {
  for_each = toset(local.access_roles)
  name     = "AR_${each.value}_${var.environment}"
  comment  = "Access role — managed by Terraform."
}

resource "snowflake_account_role" "functional" {
  for_each = toset(local.functional_roles)
  name     = "FR_${each.value}_${var.environment}"
  comment  = "Functional role — managed by Terraform."
}

# --- Functional role -> access role inheritance ---------------------------

# LOADER inherits RAW_WRITE (and RAW_READ via that role's own grant below).
resource "snowflake_grant_account_role" "loader_raw_write" {
  role_name        = snowflake_account_role.access["RAW_WRITE"].name
  parent_role_name = snowflake_account_role.functional["LOADER"].name
}

# TRANSFORMER reads RAW and writes ANALYTICS.
resource "snowflake_grant_account_role" "transformer_raw_read" {
  role_name        = snowflake_account_role.access["RAW_READ"].name
  parent_role_name = snowflake_account_role.functional["TRANSFORMER"].name
}

resource "snowflake_grant_account_role" "transformer_analytics_write" {
  role_name        = snowflake_account_role.access["ANALYTICS_WRITE"].name
  parent_role_name = snowflake_account_role.functional["TRANSFORMER"].name
}

# ANALYST reads ANALYTICS only.
resource "snowflake_grant_account_role" "analyst_analytics_read" {
  role_name        = snowflake_account_role.access["ANALYTICS_READ"].name
  parent_role_name = snowflake_account_role.functional["ANALYST"].name
}

# A WRITE access role implies READ on the same database.
resource "snowflake_grant_account_role" "raw_write_implies_read" {
  role_name        = snowflake_account_role.access["RAW_READ"].name
  parent_role_name = snowflake_account_role.access["RAW_WRITE"].name
}

resource "snowflake_grant_account_role" "analytics_write_implies_read" {
  role_name        = snowflake_account_role.access["ANALYTICS_READ"].name
  parent_role_name = snowflake_account_role.access["ANALYTICS_WRITE"].name
}

# --- Roll functional roles up to SYSADMIN ---------------------------------
# Keeps the SYSADMIN role able to see/manage everything created here, per
# Snowflake's recommended hierarchy (custom roles should sit under SYSADMIN).

resource "snowflake_grant_account_role" "functional_to_sysadmin" {
  for_each = snowflake_account_role.functional

  role_name        = each.value.name
  parent_role_name = "SYSADMIN"
}
