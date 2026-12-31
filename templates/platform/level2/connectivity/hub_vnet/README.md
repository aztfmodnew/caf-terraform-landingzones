# Level 2 Connectivity — Classic Hub-and-Spoke (VNet Hub)

This template provides the **traditional Hub-and-Spoke** connectivity pattern in `level2` as an alternative to Virtual WAN (`virtual_wans/` + `virtual_hubs/`).

Spoke landing zones (`level3`) connect to this Hub VNet via `vnet_peerings_v1` (with `allow_gateway_transit = true` on the hub side and `use_remote_gateways = true` on spokes when a VPN or ExpressRoute gateway is enabled).

## Composable optional capabilities

Every enterprise platform can toggle individual networking capabilities independently without changing the Level 3/4 contract:

| Capability | Toggle in `ignite.yaml` | Included subnets / resources | Alternative when disabled |
| :--- | :--- | :--- | :--- |
| **Azure Firewall** | `enable_azure_firewall` | `AzureFirewallSubnet` (`/26`) + Firewall + Policy | Third-party NVA or direct NSG/UDR routing |
| **Azure DNS Private Resolver** | `enable_private_dns_resolver` | `snet-dns-inbound` (`/28`) + `snet-dns-outbound` (`/28`) | Azure Firewall DNS Proxy or custom DNS VMs |
| **ExpressRoute Gateway** | `enable_express_route` | `GatewaySubnet` (`/27`) + ExpressRoute Gateway + Circuit | Cloud-only or VPN Gateway |
| **VPN Gateway** | `enable_vpn_gateway` | `GatewaySubnet` (`/27`) + VPN Gateway | Cloud-only or ExpressRoute |
| **Azure Bastion** | `enable_bastion` | `AzureBastionSubnet` (`/26`) + Bastion Host | Private jumpbox / DevBox / GitOps agents |
| **DDoS Protection Plan** | `enable_ddos_protection` | Standard DDoS Protection Plan attached to Hub VNet | Basic platform DDoS protection |

## Central Private DNS Zones

See [`private_dns.tfvars.example`](./private_dns.tfvars.example) for the standard Private DNS Zones (`vaultcore`, `blob`, `azurewebsites`, `cognitiveservices`, `openai`, `services.ai`, `search`) and their Hub VNet links (`private_dns_vnet_links`) required by the Web App, AI, and SAP workload blueprints.

## Deploying with Rover

```bash
rover -lz /tf/caf/landingzones/caf_solution \
  -var-folder /tf/caf/platform/configuration/level2/connectivity/hub_vnet \
  -tfstate connectivity_hub_vnet_prod.tfstate \
  -level level2 \
  -env <caf_environment> \
  -a plan
```
