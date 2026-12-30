# Generic Azure Subscription Vending Machine (ASVM) Template

This template provides a **generic, customer-agnostic** Subscription Vending Machine pattern for provisioning **Level 3 Application Landing Zones** (multi-subscription) and preparing **Level 4 Workloads**, supporting both **Monorepo** and **Multirepo** GitOps layouts.

## How it fits in the CAF level hierarchy

| Level | Responsibility | State isolation |
| :--- | :--- | :--- |
| `level0` | Launchpad (`tfstate` storage accounts, Key Vaults, OIDC identities, optional `gitops_agents`) | `caf_launchpad.tfstate` |
| `level1` | Platform foundations (Management Groups / ALZ, subscriptions, central logging & security) | One `.tfstate` per foundation |
| `level2` | Shared services, connectivity (Hub / vWAN, Firewall, Private DNS), and **ASVM** (`level2/asvm`) | One `.tfstate` per domain |
| `level3` | **Application Landing Zones** vended by ASVM (subscription, MG placement, spoke VNet, peering, `tfstate` container, OIDC identity) | Dedicated container + `<lz>_level3.tfstate` |
| `level4` | **Workloads** deployed on top of a `level3` Landing Zone (AKS, Web Apps, Data/AI, Databases) | Dedicated `<app>_level4.tfstate` |

## Monorepo vs. Multirepo OIDC contract

Both topologies share the **exact same Terraform & Rover contract** (`landingzone.tfvars` + `tfstates` chaining). Only the OIDC federated credential subject on the vended identity changes:

- **Monorepo** (`platform/` + `workloads/level3/<lz>/` + `workloads/level4/<app>/` in one repository):
  - Federated credential subject: `repo:<org>/<platform-repo>:environment:<lz-name>`
  - Each landing zone/workload uses its own GitHub Environment with scoped `AZURE_CLIENT_ID` and `AZURE_TARGET_SUBSCRIPTION_ID`.
- **Multirepo** (`platform/` in the platform repo; each team owns `<workload-repo>`):
  - Federated credential subject: `repo:<org>/<workload-repo>:environment:<env>`
  - ASVM vends the subscription, `level3`/`level4` state containers, and OIDC identity; the workload repository calls the reusable `rover.yaml` / `workload-deploy.yaml` workflow.

## Files in this template

- `subscriptions.asvm.yaml` — Multi-subscription vending definition rendered by CAF Ansible (`level3/<landingzone_definition>/subscriptions`).
- `tfstates.asvm.yaml` — Defines the `level3` subscription vending state and per-landing-zone `level3` & `level4` state containers/workspaces.
- `landingzone_level3.tfvars.example` — Reference `landingzone.tfvars` for an Application Landing Zone consuming `level2` connectivity/platform states.

## Quick usage

1. Enable `enable_azure_subscription_vending_machine: True` in your platform `ignite.yaml` and deploy `level0` → `level2` (including `level2/asvm`).
2. Define your target subscriptions and landing zones in your definition file (see `templates/asvm/orion/ignite.yaml` for a full Ansible-driven example, or instantiate `landingzone_level3.tfvars.example` directly in `workloads/level3/<lz_name>/`).
3. Deploy the Level 3 landing zone with Rover:

```bash
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level3/<lz_name> \
  -tfstate <lz_name>_level3.tfstate \
  -level level3 \
  -env <caf_environment> \
  -a apply
```

4. Deploy one or more Level 4 workloads on top of it using `templates/workloads/level4_starter/`.
