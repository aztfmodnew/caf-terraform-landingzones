# `caf_alz` Add-On — Modern Azure Landing Zones (AVM) + AMBA + Optional EPAC

This `level1` add-on replaces the legacy `caf_eslz` (`Azure/caf-enterprise-scale/azurerm v6.3.1`, pinned to `azurerm ~> 3.108`) with the official Microsoft **`Azure/avm-ptn-alz/azurerm`** (`~> 0.24.0`) pattern powered by `Azure/alz` and `azure/azapi`.

## Supported Governance Modes (`governance_mode`)

| Mode | Default? | What Terraform (`caf_alz`) manages | What EPAC manages | Best for |
| :--- | :---: | :--- | :--- | :--- |
| **`terraform_alz`** | ✅ Default | Management Groups, subscription placement, ALZ Policy Definitions/Assignments, and **native AMBA** (`enable_amba = true`) | None (single Terraform + Rover toolchain) | Most organizations & turnkey `platform-starter` deployments |
| **`epac`** | Opt-in | Management Groups (`epac_mg_only` architecture with `archetypes: []`) + subscription placement only | All Azure Policies, Policy Exemptions, Remediations, and AMBA | Large enterprises already operating Enterprise Policy as Code (EPAC) |

## Deploying with Rover (`level1/alz`)

```bash
rover -lz /tf/caf/landingzones/caf_solution/add-ons/caf_alz \
  -var-folder /tf/caf/platform/configuration/level1/alz \
  -tfstate alz_level1.tfstate \
  -level level1 \
  -env <caf_environment> \
  -a plan
```

See [`examples/terraform_alz_with_amba.tfvars.example`](./examples/terraform_alz_with_amba.tfvars.example) and [`examples/epac_mg_only.tfvars.example`](./examples/epac_mg_only.tfvars.example) for ready-to-copy `.tfvars` configurations.
