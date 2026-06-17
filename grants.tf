# ---------------------------------------------------------------------------
# Privilege grants
#
# Privileges are attached only to ACCESS roles. Functional roles receive them
# by inheritance (see roles.tf). Grants cover three levels:
#   1. Warehouse usage (so a role can run queries)
#   2. Database + schema usage (so a role can navigate the namespace)
#   3. Table/view privileges on current AND future objects (the actual data)
# ---------------------------------------------------------------------------

# --- 1. Warehouse usage ----------------------------------------------------

resource "snowflake_grant_privileges_to_account_role" "loader_wh" {
  account_role_name = snowflake_account_role.access["RAW_WRITE"].name
  privileges        = ["USAGE", "OPERATE"]

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.this["loading"].name
  }
}

resource "snowflake_grant_privileges_to_account_role" "transformer_wh" {
  account_role_name = snowflake_account_role.access["ANALYTICS_WRITE"].name
  privileges        = ["USAGE", "OPERATE"]

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.this["transforming"].name
  }
}

resource "snowflake_grant_privileges_to_account_role" "analyst_wh" {
  account_role_name = snowflake_account_role.access["ANALYTICS_READ"].name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.this["reporting"].name
  }
}

# --- 2. Database usage -----------------------------------------------------
# Map each access role to the database it operates on so usage can be granted
# in a single loop rather than four near-identical blocks.

locals {
  db_usage = {
    RAW_READ        = "raw"
    RAW_WRITE       = "raw"
    ANALYTICS_READ  = "analytics"
    ANALYTICS_WRITE = "analytics"
  }
}

resource "snowflake_grant_privileges_to_account_role" "db_usage" {
  for_each = local.db_usage

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.this[each.value].name
  }
}

# --- 3. Schema usage + object privileges -----------------------------------
# READ roles get USAGE on every schema in their database, plus SELECT on all
# current and future tables/views. WRITE roles additionally get create/DML.

# READ: usage on all schemas in the database
resource "snowflake_grant_privileges_to_account_role" "read_schema_usage" {
  for_each = {
    RAW_READ       = "raw"
    ANALYTICS_READ = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["USAGE"]

  on_schema {
    all_schemas_in_database = snowflake_database.this[each.value].name
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_schema_usage_future" {
  for_each = {
    RAW_READ       = "raw"
    ANALYTICS_READ = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["USAGE"]

  on_schema {
    future_schemas_in_database = snowflake_database.this[each.value].name
  }
}

# READ: SELECT on all + future tables in the database
resource "snowflake_grant_privileges_to_account_role" "read_tables" {
  for_each = {
    RAW_READ       = "raw"
    ANALYTICS_READ = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["SELECT"]

  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_database        = snowflake_database.this[each.value].name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_tables_future" {
  for_each = {
    RAW_READ       = "raw"
    ANALYTICS_READ = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["SELECT"]

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_database        = snowflake_database.this[each.value].name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "read_views_future" {
  for_each = {
    RAW_READ       = "raw"
    ANALYTICS_READ = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["SELECT"]

  on_schema_object {
    future {
      object_type_plural = "VIEWS"
      in_database        = snowflake_database.this[each.value].name
    }
  }
}

# WRITE: create objects within every schema in the database
resource "snowflake_grant_privileges_to_account_role" "write_schema_create" {
  for_each = {
    RAW_WRITE       = "raw"
    ANALYTICS_WRITE = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["CREATE TABLE", "CREATE VIEW", "CREATE STAGE", "CREATE FILE FORMAT"]

  on_schema {
    all_schemas_in_database = snowflake_database.this[each.value].name
  }
}

# WRITE: full DML on all + future tables
resource "snowflake_grant_privileges_to_account_role" "write_tables" {
  for_each = {
    RAW_WRITE       = "raw"
    ANALYTICS_WRITE = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["SELECT", "INSERT", "UPDATE", "DELETE", "TRUNCATE"]

  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_database        = snowflake_database.this[each.value].name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "write_tables_future" {
  for_each = {
    RAW_WRITE       = "raw"
    ANALYTICS_WRITE = "analytics"
  }

  account_role_name = snowflake_account_role.access[each.key].name
  privileges        = ["SELECT", "INSERT", "UPDATE", "DELETE", "TRUNCATE"]

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_database        = snowflake_database.this[each.value].name
    }
  }
}
