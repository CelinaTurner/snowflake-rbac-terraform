terraform {
  required_version = ">= 1.6.0"

  required_providers {
    snowflake = {
      # Provider moved from Snowflake-Labs/snowflake to the official
      # snowflakedb namespace. v2.x is the current major line.
      source  = "snowflakedb/snowflake"
      version = "~> 2.0"
    }
  }

  # Remote state is recommended for any real environment so that state is
  # shared across CI runs and team members. An example S3/Azure backend is
  # left commented out below — see README for setup notes.
  #
  # backend "azurerm" {
  #   resource_group_name  = "tfstate-rg"
  #   storage_account_name = "tfstatesnowflake"
  #   container_name       = "tfstate"
  #   key                  = "snowflake-rbac.tfstate"
  # }
}
