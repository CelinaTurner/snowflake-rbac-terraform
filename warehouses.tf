# ---------------------------------------------------------------------------
# Resource monitor — caps credit consumption for the whole account and
# suspends warehouses if the monthly quota is exhausted. Cheap insurance
# against a runaway query in a demo account.
# ---------------------------------------------------------------------------

resource "snowflake_resource_monitor" "monthly" {
  provider = snowflake.sysadmin

  name         = "RM_MONTHLY_${var.environment}"
  credit_quota = var.monthly_credit_quota
  frequency    = "MONTHLY"
  start_timestamp = "IMMEDIATELY"

  # Notify at 80% / 90%, suspend new queries at 100%, hard-suspend at 110%.
  notify_triggers            = [80, 90]
  suspend_trigger            = 100
  suspend_immediate_trigger  = 110
}

# ---------------------------------------------------------------------------
# Warehouses — one per workload (loading / transforming / reporting) so each
# can be sized and monitored independently and so credit usage is attributable
# to a workload rather than pooled.
# ---------------------------------------------------------------------------

resource "snowflake_warehouse" "this" {
  provider = snowflake.sysadmin
  for_each = var.warehouses

  name           = "${upper(each.key)}_WH_${var.environment}"
  warehouse_size = each.value.size
  warehouse_type = "STANDARD"

  auto_suspend        = each.value.auto_suspend
  auto_resume         = true
  initially_suspended = each.value.initially_suspended

  min_cluster_count = each.value.min_cluster
  max_cluster_count = each.value.max_cluster
  scaling_policy    = "STANDARD"

  resource_monitor = snowflake_resource_monitor.monthly.name

  comment = "Managed by Terraform — ${each.key} workload."
}
