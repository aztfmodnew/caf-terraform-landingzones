# `caf_solution/add-ons/` — Inventory & Compatibility Matrix

Add-ons extend `caf_solution` with specialized standalone landing zone modules (ALZ Enterprise-Scale, AKS apps/agents, DevOps agents, Databricks, HashiCorp Vault, Terraform Cloud, etc.).

| Add-on | Status | Terraform | `azurerm` | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `azure_devops` | Active | `>= 1.8.0` | via `caf ~> 5.3.0` | Uses `aztfmodnew/caf/azurerm ~> 5.3.0` & `aztfmodnew/azurecaf >= 3.1.0` |
| `azure_devops_agent` | Active | `>= 1.8.0` | via `caf ~> 5.3.0` | Uses `aztfmodnew/caf/azurerm ~> 5.3.0` & `aztfmodnew/azurecaf >= 3.1.0` |
| `azure_devops_v1` | Active | `>= 1.8.0` | `>= 4.0.0` | Standalone Azure DevOps provider add-on |
| `aks_applications` | Active | `>= 1.8.0` | `>= 4.0.0` | Helm/Kubernetes app deployment on AKS |
| `aks_applications_v2` | Active (Updated) | `>= 1.8.0` | `>= 4.0.0` | Updated from `azurerm ~> 2.99.0`; fixed `keyvault_id` typo |
| `aks_azure_devops_agents` | Active | `>= 1.8.0` | `>= 4.0.0` | Self-hosted AzDO agents on AKS |
| `aks_gitlab_agents` | Active | `>= 1.8.0` | `>= 4.0.0` | Self-hosted GitLab agents on AKS |
| `aks-secure-baseline` | Active | `>= 1.8.0` | `>= 4.0.0` | AKS secure baseline add-on |
| `aks_secure_baseline_v2` | Active (Updated) | `>= 1.8.0` | N/A (k8s/flux) | Updated `required_version` from `>= 1.3.5` |
| `caf_alz` | **Active (Recommended)** | `>= 1.12.0` | N/A (`Azure/alz` + `azapi ~> 2.14`) | Modern ALZ + native **AMBA** via `Azure/avm-ptn-alz/azurerm ~> 0.24.0` (`governance_mode = "terraform_alz"` default, `"epac"` opt-in) |
| `caf_eslz` | Legacy ALZ v6 | `>= 1.8.0` | `~> 3.108` | Pinned by upstream `Azure/caf-enterprise-scale/azurerm v6.3.1`; replaced by [`caf_alz`](./caf_alz/README.md) |
| `cross_tenant_hub_connection` | Active | `>= 1.8.0` | `>= 4.0.0` | Cross-tenant vHub peering helper |
| `databricks_v1` | Active | `>= 1.8.0` | `>= 4.0.0` | Uses `aztfmodnew/azurecaf >= 3.1.0` |
| `hashicorp_vault_secrets` | Active (Updated) | `>= 1.8.0` | `>= 4.0.0` | Updated from `azurerm ~> 2.43` |
| `helm-charts` | Active | `>= 1.8.0` | `>= 4.0.0` | Generic Helm chart deployer |
| `secrets-store-csi-driver-provider-azure` | Active | `>= 1.8.0` | `>= 4.0.0` | Key Vault CSI driver for AKS |
| `terraform_cloud` | Active (Updated) | `>= 1.8.0` | `>= 4.0.0` | Updated from `azurerm ~> 2.81` |
| `aad-pod-identity` | **Deprecated** | `>= 1.8.0` | `>= 4.0.0` | Deprecated by Microsoft; use Entra Workload ID for AKS |
