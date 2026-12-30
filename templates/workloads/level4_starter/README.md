# Level 4 Workload Starter Template

Use this starter folder to deploy any application workload (**Level 4**) on top of a vended **Level 3 Application Landing Zone**.

It works identically in:
- **Monorepo mode**: copy this folder into `workloads/level4/<workload_name>/` inside your platform repository.
- **Multirepo mode**: place these files in a dedicated workload repository and invoke the reusable `rover.yaml` / `workload-deploy.yaml` workflow with your team's OIDC identity.

## State chaining

`landingzone.tfvars` declares a read-only dependency on the parent `level3` landing zone (`level = "lower"`). Rover automatically resolves the `level3` storage account via Azure tags (`caf_environment` + `level`) so your Level 4 workload can reference spoke VNets, subnets, Private DNS zones, and Key Vaults via `lz_key` without hardcoding resource IDs.

## Deploying with Rover

```bash
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level4/<workload_name> \
  -tfstate <workload_name>_level4.tfstate \
  -level level4 \
  -env <caf_environment> \
  -a plan
```
