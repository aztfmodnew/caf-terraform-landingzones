# Reference Workload Blueprint — AI Landing Zone (Azure AI Services / Foundry)

This blueprint deploys a private-by-default **AI Landing Zone (`level3` + `level4`)** using `caf_solution` and the `ai_services` module in `aztfmodnew/caf/azurerm ~> 5.1.0`:

- **`level3` (`lz_ai`)**: Spoke VNet (`snet-ai-pe` for Private Endpoints + `snet-ai-app` for AI apps/APIM), Hub VNet peering (`vnet_peerings_v1`), and User Assigned Managed Identity (`ai_operator_uami`).
- **`level4` (`ai_demo`)**: Azure AI Services (`ai_services`, `local_auth_enabled = false`, `public_network_access_enabled = false`, `network_acls.default_action = "Deny"`, Private Endpoint), AI Foundry Project (`cognitive_account_project`), Model Deployment (`cognitive_deployment` — `gpt-4o-mini`), Azure AI Search (`search_services`, Entra ID only + Private Endpoint), RBAC Key Vault (Private Endpoint), Storage Account (Private Endpoint), and least-privilege `role_mapping` for `ai_operator_uami`.

Works identically in **Monorepo** (`workloads/level3/lz-ai` + `workloads/level4/ai-demo`) and **Multirepo** modes.

## Deploying with Rover

```bash
# 1. Level 3 Application Landing Zone
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level3/lz-ai \
  -tfstate lz_ai_level3.tfstate \
  -level level3 -env <caf_environment> -a apply

# 2. Level 4 AI Workload
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level4/ai-demo \
  -tfstate ai_demo_level4.tfstate \
  -level level4 -env <caf_environment> -a apply
```
