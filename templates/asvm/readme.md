# Azure Subscription Vending Machine (ASVM) Templates

This directory contains templates for vending **multi-subscription Level 3 Application Landing Zones** and preparing **Level 4 Workloads**.

## Available templates

- **[`generic/`](./generic/README.md)** *(Recommended)* — Customer-agnostic ASVM starter for vending subscriptions, isolated `level3`/`level4` `tfstate` containers, and OIDC-scoped workloads in **monorepo** or **multirepo** layouts.
- **[`orion/`](./orion/readme.md)** — Reference Data & AI landing zone vending template:

```bash
/tf/caf/landingzones/templates/asvm/orion/deploy_template.sh
```

See also:
- [`templates/workloads/level4_starter/`](../workloads/level4_starter/README.md) for deploying Level 4 workloads on top of a vended Level 3 landing zone.
- [`documentation/architecture/multi_subscription_asvm_workloads.md`](../../documentation/architecture/multi_subscription_asvm_workloads.md) for the full multi-subscription architecture guide.