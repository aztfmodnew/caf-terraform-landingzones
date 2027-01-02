# Data & Analytics Landing Zone Blueprint (`level3` + `level4`)

This blueprint deploys a private-by-default **Data & Analytics Landing Zone (`level3` + `level4`)** using `caf_solution` and `aztfmodnew/caf/azurerm ~> 5.3.0`:

- **`level3` (`lz_data_level3`)**: Spoke VNet (`private_endpoint_vnet_policies = "Basic"`) with dedicated Databricks host/container delegated subnets (`snet-dbw-public`, `snet-dbw-private`) and `snet-pe`, Hub VNet peering, and User-Assigned Managed Identity (`data_engineer_uami`).
- **`level4` (`data_demo`)**:
  - ADLS Gen2 Storage Account (`storage_accounts`, `is_hns_enabled = true`, `public_network_access = "Disabled"`, `allowed_copy_scope = "AAD"`, Private Endpoint for `dfs` and `blob`).
  - Azure Data Factory (`data_factory`, `public_network_enabled = false`, SystemAssigned identity, Private Endpoint).
  - Azure Databricks Workspace (`databricks_workspaces`, `sku = "premium"`, `public_network_access_enabled = false`, `network_security_group_rules_required = "NoAzureDatabricksRules"`, VNet-injected `no_public_ip = true`).
  - RBAC Key Vault (`keyvaults`, `rbac_authorization_enabled = true`, `public_network_access_enabled = false`, Private Endpoint, diagnostics).
  - Least-privilege `role_mapping`: `Storage Blob Data Contributor` on ADLS Gen2 and `Key Vault Secrets User` on Key Vault for `data_engineer_uami`.
