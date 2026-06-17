output "databases" {
  description = "Databases created by this configuration."
  value       = { for k, db in snowflake_database.this : k => db.name }
}

output "warehouses" {
  description = "Warehouses created by this configuration."
  value       = { for k, wh in snowflake_warehouse.this : k => wh.name }
}

output "access_roles" {
  description = "Object-bound access roles."
  value       = [for r in snowflake_account_role.access : r.name]
}

output "functional_roles" {
  description = "Job-function roles granted to users."
  value       = [for r in snowflake_account_role.functional : r.name]
}

output "resource_monitor" {
  description = "Account resource monitor enforcing the monthly credit quota."
  value       = snowflake_resource_monitor.monthly.name
}
