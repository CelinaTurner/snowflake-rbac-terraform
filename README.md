# Snowflake RBAC, as Code

Infrastructure-as-code for a Snowflake account: warehouses, databases, schemas,
and a role-based access control (RBAC) model, managed with Terraform and
deployed through GitHub Actions.

The goal is to make Snowflake access **reviewable and reproducible** — every
warehouse, role, and grant is defined in version control, changes go through a
pull request with a visible plan, and nothing is clicked together by hand in
the UI.

## What it provisions

| Layer | Objects |
|-------|---------|
| Compute | `LOADING_WH`, `TRANSFORMING_WH`, `REPORTING_WH` + a monthly resource monitor |
| Storage | `RAW` and `ANALYTICS` databases, each with staging / landing / marts schemas |
| Access roles | `RAW_READ`, `RAW_WRITE`, `ANALYTICS_READ`, `ANALYTICS_WRITE` |
| Functional roles | `LOADER`, `TRANSFORMER`, `ANALYST` |

## The RBAC model

Access is split into two kinds of role, which is the pattern Snowflake
recommends for anything beyond a toy account:

- **Access roles** are bound to an object and a privilege level (e.g. "read
  everything in `ANALYTICS`"). They are never granted to people.
- **Functional roles** map to a job function and are granted to users. They are
  assembled by inheriting whichever access roles that function needs.

```
USER ──▶ FUNCTIONAL ROLE ──▶ ACCESS ROLE(S) ──▶ object privileges
                                  │
                  all functional roles roll up to SYSADMIN
```

So onboarding a person is "grant them `FR_ANALYST`"; changing what analysts can
touch is editing one inheritance edge, not hunting down scattered grants. Grants
also cover **future** tables and views, so newly created objects inherit the
right access automatically.

## Layout

```
.
├── versions.tf      # terraform + provider version pins
├── providers.tf     # key-pair (JWT) auth; SECURITYADMIN + SYSADMIN aliases
├── variables.tf     # connection + sizing inputs
├── warehouses.tf    # warehouses + resource monitor
├── databases.tf     # databases + schemas
├── roles.tf         # access roles, functional roles, hierarchy
├── grants.tf        # privilege grants (current + future objects)
├── outputs.tf
└── .github/workflows/terraform.yml   # fmt → validate → plan (PR) → apply (main)
```

## Prerequisites

1. A Snowflake account and a service user set up for key-pair auth:

   ```sql
   USE ROLE ACCOUNTADMIN;
   CREATE USER TERRAFORM_SVC TYPE = SERVICE
     COMMENT = 'Service user for Terraform'
     RSA_PUBLIC_KEY = '<public key, no header/footer>';
   GRANT ROLE SYSADMIN      TO USER TERRAFORM_SVC;
   GRANT ROLE SECURITYADMIN TO USER TERRAFORM_SVC;
   ```

2. Terraform >= 1.6.

## Running locally

```bash
# Supply credentials as environment variables (preferred over a tfvars file)
export TF_VAR_snowflake_organization_name="MYORG"
export TF_VAR_snowflake_account_name="MYACCOUNT"
export TF_VAR_snowflake_user="TERRAFORM_SVC"
export TF_VAR_snowflake_private_key="$(cat ~/.snowflake/terraform_svc.p8)"

terraform init
terraform plan
terraform apply
```

To stand up a second environment, change one variable: `-var environment=PROD`.

## CI/CD

`.github/workflows/terraform.yml` runs on every pull request and on merges to
`main`:

- **Pull request** → `fmt -check`, `init`, `validate`, `plan`. The plan is
  posted back as a PR comment so a reviewer approves the exact diff.
- **Merge to `main`** → the same steps, then `apply` of the saved plan.

Credentials are stored as repository secrets (`SNOWFLAKE_ORGANIZATION_NAME`,
`SNOWFLAKE_ACCOUNT_NAME`, `SNOWFLAKE_USER`, `SNOWFLAKE_PRIVATE_KEY`) and injected
as `TF_VAR_*`. No secret ever lives in the repository.

## Notes & next steps

- State is local by default; the `azurerm` backend in `versions.tf` is the
  starting point for shared remote state.
- A real deployment would add per-environment workspaces (or directories) and
  pull warehouse sizing from environment-specific tfvars.
- Provider: [`snowflakedb/snowflake`](https://registry.terraform.io/providers/snowflakedb/snowflake/latest)
  v2.x. Earlier examples on the web reference the deprecated
  `Snowflake-Labs/snowflake` source and the old `snowflake_role` /
  `snowflake_*_grant` resources — this repo uses the current
  `snowflake_account_role` / `snowflake_grant_privileges_to_account_role`
  resources.

---

*Built as a portfolio project to demonstrate infrastructure-as-code and DataOps
practices on Snowflake.*
