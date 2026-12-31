# Multi-Subscription Architecture, ASVM, and Workloads (Level 0–Level 4)

This guide explains how the `aztfmodnew` CAF ecosystem works together to deploy **any variation of platform and workloads** across **multiple Azure subscriptions** using **Rover**, **Azure Subscription Vending Machine (ASVM)**, and **OIDC**, in either **Monorepo** or **Multirepo** mode.

---

## 1. Repository & Version Alignment

| Layer | Repository | Role | Current Aligned Baseline |
| :--- | :--- | :--- | :--- |
| Naming Provider | `aztfmodnew/terraform-provider-azurecaf` | Generates & validates Azure CAF resource names | `>= 3.1.0` (latest `v4.1.0`) |
| Core Terraform Module | `aztfmodnew/terraform-azurerm-caf` | Provisions Azure resources (`aztfmodnew/caf/azurerm`) | `~> 5.2.0` |
| Landing Zones Engine | `aztfmodnew/caf-terraform-landingzones` | `caf_launchpad`, `caf_solution`, Ansible & ASVM templates | `main` (references `~> 5.2.0`) |
| Execution Runtime | `aztfmodnew/rover` | Docker container + Terraform/state wrapper CLI | `aztfmodnew/rover:1.17.3-2612.3017`+ |
| Configuration Starter | `aztfmodnew/caf-terraform-landingzones-platform-starter` | Universal starter template for platform & workloads | `main` |

---

## 2. Level Hierarchy & State Chaining

Each level owns isolated Terraform state files (`.tfstate`) stored in dedicated Azure Storage Accounts created by `level0` and tagged with `caf_environment` and `level`. Higher levels consume outputs from lower levels as **read-only remote states** via `landingzone.tfstates`.

```mermaid
flowchart TD
  L0["Level 0: Launchpad & Credentials (caf_launchpad)"]
  L1["Level 1: Platform Foundations (ALZ / Management / Identity / Security)"]
  L2["Level 2: Shared Services, Connectivity (Hub/vWAN, Firewall, DNS) & ASVM"]
  L3A["Level 3: App Landing Zone A (Vended Subscription + Spoke VNet + OIDC)"]
  L3B["Level 3: App Landing Zone B (Vended Subscription + Spoke VNet + OIDC)"]
  L4A["Level 4: Workload A1 / A2 (AKS, Web App, SQL, Data/AI)"]
  L4B["Level 4: Workload B1 (App Services, Storage, Cosmos DB)"]

  L0 --> L1
  L1 --> L2
  L2 --> L3A
  L2 --> L3B
  L3A --> L4A
  L3B --> L4B
```

### Deployment order with Rover

1. **Level 0 (Bootstrap)**:
   ```bash
   rover -lz /tf/caf/landingzones/caf_launchpad \
     -var-folder /tf/caf/platform/configuration/level0/launchpad \
     -level level0 -launchpad -env <caf_environment> -a apply
   ```
2. **Level 1 & Level 2 (Platform & ASVM)**:
   ```bash
   rover -lz /tf/caf/landingzones/caf_solution \
     -var-folder /tf/caf/platform/configuration/level1/<component> \
     -level level1 -env <caf_environment> -a apply
   ```
3. **Level 3 (Vended Application Landing Zones)**:
   ```bash
   rover -lz /tf/caf/landingzones/caf_solution \
     -var-folder /tf/caf/workloads/level3/<lz_name> \
     -tfstate <lz_name>_level3.tfstate \
     -level level3 -env <caf_environment> -a apply
   ```
4. **Level 4 (Application Workloads)**:
   ```bash
   rover -lz /tf/caf/landingzones/caf_solution \
     -var-folder /tf/caf/workloads/level4/<workload_name> \
     -tfstate <workload_name>_level4.tfstate \
     -level level4 -env <caf_environment> -a apply
   ```

---

## 3. Azure Subscription Vending Machine (ASVM)

Enable ASVM in your platform `ignite.yaml`:

```yaml
bootstrap:
  auth_mode: oidc
  enable_azure_subscription_vending_machine: True
```

What ASVM automates for every new Application Landing Zone:
1. **Subscription creation / placement** under the target Management Group (`templates/asvm/generic/subscriptions.asvm.yaml`).
2. **Isolated state containers** for `level3` and `level4` in the launchpad storage accounts (`templates/asvm/generic/tfstates.asvm.yaml`).
3. **Least-privilege OIDC identity**: read-only access to required lower-level `.tfstate` blobs + contributor/owner scope restricted to the vended subscription and its own `level3`/`level4` `.tfstate` containers.

---

## 4. Monorepo vs. Multirepo Configuration Strategy

Both models use the **exact same `landingzone.tfvars` contract** and the same reusable workflows (`rover.yaml` and `workload-deploy.yaml`).

| Aspect | Monorepo | Multirepo |
| :--- | :--- | :--- |
| **Repo layout** | `platform/` + `workloads/level3/<lz>/` + `workloads/level4/<app>/` in one repo | `platform/` in platform repo; each team owns `<workload-repo>` |
| **OIDC Federated Subject** | `repo:<org>/<platform-repo>:environment:<lz-name>` | `repo:<org>/<workload-repo>:environment:<env>` |
| **Isolation boundary** | GitHub Environments + CODEOWNERS per folder | Separate repositories + independent PR/release cycles |
| **Best for** | Small/medium teams, fast onboarding, labs & sandboxes | Enterprise scale, autonomous product teams, strict RBAC |

### Hybrid approach (recommended)
Start in **Monorepo** mode using `caf-terraform-landingzones-platform-starter` (`workloads/level3/` and `workloads/level4/`). As workload teams mature, move individual `level3`/`level4` folders into dedicated repositories and point their ASVM OIDC federated credential to the new repository — with **zero changes** to the Terraform `.tfvars` structure.

---

## 5. Platform Variations & Composable Capabilities

Rather than maintaining separate codebases per topology, `caf-terraform-landingzones` and `caf-terraform-landingzones-platform-starter` support **3 standard platform profiles** combined with **composable optional capabilities**:

| Platform Profile | Subscriptions | Connectivity (`level2`) | ASVM (`level3`/`level4`) | Best for |
| :--- | :--- | :--- | :--- | :--- |
| **1. Sandbox / Single-Sub Light** | Single (`single_reuse`) | Minimal / none | Optional (off by default) | Labs, PoCs, fast Rover & OIDC validation |
| **2. Classic Hub-and-Spoke + ASVM** | Multi-subscription | Classic Hub VNet + `vnet_peerings_v1` ([`hub_vnet/`](../../templates/platform/level2/connectivity/hub_vnet/README.md)) | **Enabled** | Mid-to-large enterprises without Virtual WAN |
| **3. Virtual WAN Enterprise + ASVM** | Multi-subscription | Virtual WAN + Virtual Hubs ([`virtual_wans/`](../../templates/platform/level2/connectivity/virtual_wans/readme.md)) | **Enabled** | Multi-region global scale, branch/SD-WAN transit |

### Composable optional capabilities (across Enterprise profiles)

| Toggle (`platform_features.*`) | When `true` | Common alternative when `false` |
| :--- | :--- | :--- |
| `enable_express_route` | ExpressRoute Circuit + Gateway | Cloud-only or VPN Gateway |
| `enable_vpn_gateway` | Site-to-Site / P2S VPN Gateway | Cloud-only or ExpressRoute |
| `enable_private_dns_resolver` | Azure DNS Private Resolver (inbound/outbound endpoints) | Azure Firewall DNS Proxy or custom DNS forwarders |
| `enable_azure_firewall` | Central Azure Firewall + Firewall Policies | Third-party NVA or NSG/UDR-only |
| `enable_bastion` | Azure Bastion in Hub VNet | Private jumpbox / DevBox / self-hosted runners |
| `enable_ddos_protection` | Standard DDoS Protection Plan on Hub | Platform basic DDoS protection |
| `enable_gitops_agents` | Self-hosted Rover runners (`level0/gitops_agents`) | GitHub-hosted runners (during bootstrap/sandbox) |

---

## 6. Related Templates & Reference Blueprints

- **ALZ Governance & AMBA (`level1`)**: [`caf_solution/add-ons/caf_alz/README.md`](../../caf_solution/add-ons/caf_alz/README.md) *(Modern `Azure/avm-ptn-alz/azurerm` with native AMBA in `terraform_alz` mode and opt-in `epac` MG-only mode)*
- Classic Hub-and-Spoke (`level2`): [`templates/platform/level2/connectivity/hub_vnet/README.md`](../../templates/platform/level2/connectivity/hub_vnet/README.md)
- Generic ASVM (`level3`): [`templates/asvm/generic/README.md`](../../templates/asvm/generic/README.md)
- Data & AI ASVM reference (`orion`): [`templates/asvm/orion/readme.md`](../../templates/asvm/orion/readme.md)
- **End-to-End Reference Workloads (`level3` + `level4`)**:
  - **Private Web App**: [`templates/workloads/webapp_private/README.md`](../../templates/workloads/webapp_private/README.md) *(Private Linux Web App + Key Vault + Storage)*
  - **AI Landing Zone**: [`templates/workloads/ai_landing_zone/README.md`](../../templates/workloads/ai_landing_zone/README.md) *(Azure OpenAI / AI Services + RBAC Key Vault + Storage + Private Endpoints)*
  - **SAP on Azure**: [`templates/workloads/sap_landing_zone/README.md`](../../templates/workloads/sap_landing_zone/README.md) *(Multi-tier SAP Spoke VNet + Azure NetApp Files + Recovery Services Vault)*
- Minimal Level 4 Workload starter: [`templates/workloads/level4_starter/README.md`](../../templates/workloads/level4_starter/README.md)
- Reusable OIDC workflows: [`templates/pipelines/.github/workflows/`](../../templates/pipelines/.github/workflows/)

### Validating generated `.tfvars` (3-tier strategy)

1. **Tier 1 — Syntax & formatting (offline CI)**: `pre-commit` (`terraform_fmt`, YAML syntax, EOF/whitespace).
2. **Tier 2 — Offline E2E schema, Jinja2/Ansible & `terraform validate` (CI, \$0, no Azure credentials)**:
   - [`scripts/validate_tfvars.py`](../../scripts/validate_tfvars.py): checks zero unrendered Jinja2 tokens (`{{`, `{%`), balanced HCL braces/brackets, declared CAF variables against `caf_solution/*.tf` (532 vars) and `caf_launchpad/*.tf` (91 vars), and valid `landingzone.tfvars` level chaining.
   - [`scripts/validate_templates_jinja.py`](../../scripts/validate_templates_jinja.py) + `ansible-playbook --syntax-check`: parses all `.j2` templates and verifies `connectivity_hub_vnet.yaml` renders cleanly across `platform_features` toggle combinations.
   - `terraform init -backend=false && terraform validate` on both `caf_launchpad` and `caf_solution` against the published `aztfmodnew/caf/azurerm` `~> 5.2.0` module.
   - `terraform test` (`command = plan` with `mock_provider`) in [`caf_solution/tests/hub_and_webapp_plan.tftest.hcl`](../../caf_solution/tests/hub_and_webapp_plan.tftest.hcl), verifying full plan graphs for Hub-and-Spoke (`level2`), Private Web App (`level4`), and AI Services (`level4`) with zero Azure credentials.
3. **Tier 3 — Live Azure plan (PR / deployment CI)**: `rover -a plan` validates attribute-level schemas against the `azurerm`/`azapi`/`azurecaf` providers and real remote states.

---

## 7. Escape Hatch: Custom Terraform or AVM in Level 4 *(Not Recommended by Default)*

> [!WARNING]
> **The recommended default for `level4` is always `caf_solution` + `.tfvars`.**
> Using `caf_solution` guarantees consistent CAF naming (`azurecaf`), diagnostic settings, tagging, and governance across every workload. Only use the escape hatch below when:
> 1. A newly released or preview Azure resource is not yet available in `terraform-azurerm-caf` / `terraform-provider-azurecaf` and you cannot wait to add it upstream.
> 2. An application team already owns standalone Terraform or Azure Verified Modules (AVM) code and needs to deploy on top of a CAF `level3` landing zone.

### How it works with Rover

Rover does **not** require `-lz` to point to `caf_solution`. Any folder containing `.tf` files with `backend "azurerm" {}` can be executed by Rover at `level4`. When invoked with `-level level4 -env <caf_environment>`, Rover automatically:
1. Configures the `level4` remote backend in the launchpad storage account.
2. Injects the `level3` storage coordinates as standard Terraform variables (`TF_VAR_lower_storage_account_name`, `TF_VAR_lower_resource_group_name`, `TF_VAR_lower_container_name`, `TF_VAR_tfstate_subscription_id`).

```hcl
terraform {
  backend "azurerm" {}
}

# Automatically injected by Rover for level4 -> level3 state chaining
variable "lower_storage_account_name" {}
variable "lower_resource_group_name" {}
variable "lower_container_name" {}
variable "tfstate_subscription_id" {}

data "terraform_remote_state" "level3" {
  backend = "azurerm"
  config = {
    subscription_id      = var.tfstate_subscription_id
    resource_group_name  = var.lower_resource_group_name
    storage_account_name = var.lower_storage_account_name
    container_name       = var.lower_container_name
    key                  = "<lz_name>_level3.tfstate"
  }
}

# Consume VNet/subnets/Key Vault created by CAF in level3, then deploy azapi/AVM/custom HCL
```

Run it with the same Rover CLI or reusable `rover.yaml` workflow, pointing `-lz` / `landingzone_code_path` to your custom `level4` folder instead of `landingzones/caf_solution`:

```bash
rover -lz /tf/caf/workloads/level4/<custom_app> \
  -var-folder /tf/caf/workloads/level4/<custom_app>/env/prod \
  -tfstate <custom_app>_level4.tfstate \
  -level level4 -env <caf_environment> -a plan
```
