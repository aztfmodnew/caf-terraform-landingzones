# Reference Workload Blueprint — Private Linux Web App + Key Vault + Storage

This end-to-end blueprint demonstrates the full CAF hierarchy (**`level3` Application Landing Zone** + **`level4` Application Workload**) using 100% native `terraform-azurerm-caf` modules via `caf_solution`.

It validates every cross-level link at low Azure cost:
- **`level1`** → diagnostic logs / platform settings
- **`level2`** → Hub connectivity (Hub-and-Spoke VNet peering or Virtual WAN) & Private DNS Zones
- **`level3` (`lz_webapp`)** → Spoke VNet (`snet-app` delegated to `Microsoft.Web/serverFarms` + `snet-pe` for Private Endpoints), NSGs, hub peering, and User Assigned Managed Identity
- **`level4` (`webapp_demo`)** → Linux App Service Plan (`B1`), Private Linux Web App (VNet Integration + Private Endpoint + HTTPS-only + Application Insights), RBAC Key Vault (Private Endpoint), Storage Account (Private Endpoint), and least-privilege `role_mapping` for `webapp_uami`

## Works in Monorepo and Multirepo

- **Monorepo**: copy `level3/` to `workloads/level3/lz-webapp/` and `level4/` to `workloads/level4/webapp-demo/`.
- **Multirepo**: place `level3/` and `level4/` in the application team's repository and call `.github/workflows/workload-deploy.yaml` with the team's ASVM-vended OIDC credentials.

## Deployment commands with Rover

### 1. Deploy Level 3 Application Landing Zone (`lz_webapp`)
```bash
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level3/lz-webapp \
  -tfstate lz_webapp_level3.tfstate \
  -level level3 \
  -env <caf_environment> \
  -a apply
```

### 2. Deploy Level 4 Workload (`webapp_demo`)
```bash
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level4/webapp-demo \
  -tfstate webapp_demo_level4.tfstate \
  -level level4 \
  -env <caf_environment> \
  -a apply
```
