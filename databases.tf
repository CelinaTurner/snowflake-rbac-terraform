# ---------------------------------------------------------------------------
# Databases and schemas
#
# A two-database layout that mirrors a typical ELT flow:
#   RAW       — landing zone for ingested source data (EL of ELT)
#   ANALYTICS — modeled / transformed data exposed to consumers (T of ELT)
#
# Schemas are defined as a flat map so adding a new schema is a one-line
# change rather than a new resource block.
# ---------------------------------------------------------------------------

locals {
  databases = {
    raw       = "RAW_${var.environment}"
    analytics = "ANALYTICS_${var.environment}"
  }

  # schema key -> { database logical key, schema name }
  schemas = {
    raw_landing       = { db = "raw", name = "LANDING" }
    raw_staging       = { db = "raw", name = "STAGING" }
    analytics_staging = { db = "analytics", name = "STAGING" }
    analytics_marts   = { db = "analytics", name = "MARTS" }
  }
}

resource "snowflake_database" "this" {
  provider = snowflake.sysadmin
  for_each = local.databases

  name                        = each.value
  data_retention_time_in_days = var.environment == "PROD" ? 7 : 1
  comment                     = "Managed by Terraform."
}

resource "snowflake_schema" "this" {
  provider = snowflake.sysadmin
  for_each = local.schemas

  database = snowflake_database.this[each.value.db].name
  name     = each.value.name

  # Keep dropped objects recoverable in prod; minimize storage cost elsewhere.
  data_retention_time_in_days = var.environment == "PROD" ? 7 : 1
  comment                     = "Managed by Terraform."
}
