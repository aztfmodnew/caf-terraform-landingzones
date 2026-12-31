# Reference Workload Blueprint — SAP on Azure Landing Zone (HANA + NetApp Files)

This blueprint deploys a **SAP on Azure Landing Zone (`level3` + `level4`)** using `caf_solution` and native `aztfmodnew/caf/azurerm ~> 5.2.0` modules:

- **`level3` (`lz_sap`)**: Spoke VNet with dedicated tiers (`snet-sap-app` + `sap_app_nsg`, `snet-sap-db` + `sap_db_nsg`, and `snet-sap-netapp` delegated to `Microsoft.Netapp/volumes`) + Hub VNet peering (`vnet_peerings_v1`).
- **`level4` (`sap_demo`)**: Azure NetApp Files (`netapp_accounts` with Premium capacity pool and NFSv4.1 volume for SAP HANA `/hana/data` + `/hana/shared`), Recovery Services Vault (`recovery_vaults` with `SAPHanaDatabase` Full + 15-min Log backup policy), and Proximity Placement Group (`proximity_placement_groups`) for low-latency App/DB VM co-location.

## Deploying with Rover

```bash
# 1. Level 3 SAP Application Landing Zone
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level3/lz-sap \
  -tfstate lz_sap_level3.tfstate \
  -level level3 -env <caf_environment> -a apply

# 2. Level 4 SAP Storage & Backup Workload
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/workloads/level4/sap-demo \
  -tfstate sap_demo_level4.tfstate \
  -level level4 -env <caf_environment> -a apply
```
