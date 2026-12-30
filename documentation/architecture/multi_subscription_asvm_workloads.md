# Multi-Subscription Architecture, ASVM, and Workloads (Level 0–Level 4)

This guide explains how the `aztfmodnew` CAF ecosystem works together to deploy **any variation of platform and workloads** across **multiple Azure subscriptions** using **Rover**, **Azure Subscription Vending Machine (ASVM)**, and **OIDC**, in either **Monorepo** or **Multirepo** mode.

---

## 1. Repository & Version Alignment

| Layer | Repository | Role | Current Aligned Baseline |
| :--- | :--- | :--- | :--- |
| Naming Provider | `aztfmodnew/terraform-provider-azurecaf` | Generates & validates Azure CAF resource names | `>= 3.1.0` (latest `v4.1.0`) |
| Core Terraform Module | `aztfmodnew/terraform-azurerm-caf` | Provisions Azure resources (`aztfmodnew/caf/azurerm`) | `~> 5.0.1` |
| Landing Zones Engine | `aztfmodnew/caf-terraform-landingzones` | `caf_launchpad`, `caf_solution`, Ansible & ASVM templates | `main` (references `~> 5.0.1`) |
| Execution Runtime | `aztfmodnew/rover` | Docker container + Terraform/state wrapper CLI | `aztfmodnew/rover:1.14.6-2603.1222`+ |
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

## 5. Related Templates

- Generic ASVM (`level3`): [`templates/asvm/generic/README.md`](../../templates/asvm/generic/README.md)
- Data & AI ASVM reference (`orion`): [`templates/asvm/orion/readme.md`](../../templates/asvm/orion/readme.md)
- Level 4 Workload starter: [`templates/workloads/level4_starter/README.md`](../../templates/workloads/level4_starter/README.md)
- Reusable OIDC workflows: [`templates/pipelines/.github/workflows/`](../../templates/pipelines/.github/workflows/)
