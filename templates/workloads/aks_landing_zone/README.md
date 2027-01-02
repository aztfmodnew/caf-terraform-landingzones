# AKS Landing Zone Blueprint (`level3` + `level4`)

This blueprint deploys a private-by-default **Azure Kubernetes Service (AKS) Landing Zone (`level3` + `level4`)** using `caf_solution` and `aztfmodnew/caf/azurerm ~> 5.3.0`:

- **`level3` (`lz_aks_level3`)**: Spoke VNet (`private_endpoint_vnet_policies = "Basic"`) with dedicated `snet-aks-nodes` and `snet-pe` subnets, Hub VNet peering, and User-Assigned Managed Identity (`aks_workload_uami`).
- **`level4` (`aks_demo`)**:
  - Private AKS Cluster (`aks_clusters`, SystemAssigned identity, `private_cluster_enabled = true`, `ai_toolchain_operator_enabled = true`, `bootstrap_profile`, system + user node pools, diagnostics).
  - Private Premium Azure Container Registry (`azure_container_registries`, `zone_redundancy_enabled = true`, `public_network_access_enabled = false`, `export_policy_enabled = false`, `role_assignment_mode = "AbacRepositoryPermissions"`, Private Endpoint, diagnostics).
  - RBAC Key Vault (`keyvaults`, `rbac_authorization_enabled = true`, `public_network_access_enabled = false`, Private Endpoint, diagnostics).
  - Least-privilege `role_mapping`: `AcrPull` for the AKS cluster identity on ACR and `Key Vault Secrets User` for `aks_workload_uami` on Key Vault.
