#!/usr/bin/env python3
"""Offline Jinja2 & platform_features toggle matrix validator for CAF templates.

Validates:
  1. All .j2 templates under templates/ parse cleanly with Jinja2.
  2. connectivity_hub_vnet.yaml renders cleanly to valid YAML across multiple
     platform_features toggle combinations (Firewall, ExpressRoute, VPN, Bastion,
     Private DNS Resolver) and produces the expected subnets for each combination.
"""

from __future__ import annotations

import pathlib
import sys

import jinja2
import yaml

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEMPLATES_DIR = ROOT / "templates"

HUB_MATRIX = [
    (
        "minimal_no_optional",
        {
            "enable_azure_firewall": False,
            "enable_express_route": False,
            "enable_vpn_gateway": False,
            "enable_bastion": False,
            "enable_private_dns_resolver": False,
        },
        set(),
        set(),
    ),
    (
        "firewall_and_dns_resolver",
        {
            "enable_azure_firewall": True,
            "enable_express_route": False,
            "enable_vpn_gateway": False,
            "enable_bastion": False,
            "enable_private_dns_resolver": True,
        },
        {"AzureFirewallSubnet"},
        {"dns_inbound", "dns_outbound"},
    ),
    (
        "full_enterprise_hub",
        {
            "enable_azure_firewall": True,
            "enable_express_route": True,
            "enable_vpn_gateway": False,
            "enable_bastion": True,
            "enable_private_dns_resolver": True,
        },
        {"AzureFirewallSubnet", "GatewaySubnet", "AzureBastionSubnet"},
        {"dns_inbound", "dns_outbound"},
    ),
    (
        "vpn_without_firewall",
        {
            "enable_azure_firewall": False,
            "enable_express_route": False,
            "enable_vpn_gateway": True,
            "enable_bastion": True,
            "enable_private_dns_resolver": False,
        },
        {"GatewaySubnet", "AzureBastionSubnet"},
        set(),
    ),
]


def main() -> int:
    env = jinja2.Environment(undefined=jinja2.Undefined)
    errors: list[str] = []

    # 1. Parse all .j2 templates under templates/
    j2_files = sorted(TEMPLATES_DIR.rglob("*.j2"))
    for j2 in j2_files:
        try:
            env.parse(j2.read_text(encoding="utf-8", errors="replace"))
        except jinja2.TemplateSyntaxError as exc:
            errors.append(f"{j2.relative_to(ROOT)}:{exc.lineno}: Jinja2 syntax error: {exc.message}")

    # 2. Render connectivity_hub_vnet.yaml across all platform_features toggle combinations
    hub_tpl_path = TEMPLATES_DIR / "platform" / "services" / "connectivity_hub_vnet.yaml"
    hub_tpl = env.from_string(hub_tpl_path.read_text(encoding="utf-8"))

    for scenario, features, expected_special, expected_subnets in HUB_MATRIX:
        rendered = hub_tpl.render(
            env="prod",
            topology={
                "caf_landingzone_branch": "main",
                "platform_features": features,
            },
        )
        try:
            doc = yaml.safe_load(rendered)
        except yaml.YAMLError as exc:
            errors.append(f"connectivity_hub_vnet.yaml [{scenario}]: invalid rendered YAML: {exc}")
            continue

        vnet = doc["hub_vnet_prod"]["resources"]["connectivity"]["vnets"]["hub_region1"]
        actual_special = set((vnet.get("specialsubnets") or {}).keys())
        actual_subnets = set((vnet.get("subnets") or {}).keys())

        if actual_special != expected_special:
            errors.append(
                f"connectivity_hub_vnet.yaml [{scenario}]: specialsubnets={actual_special}, expected={expected_special}"
            )
        if actual_subnets != expected_subnets:
            errors.append(
                f"connectivity_hub_vnet.yaml [{scenario}]: subnets={actual_subnets}, expected={expected_subnets}"
            )

    print(
        f"Parsed {len(j2_files)} .j2 template(s) and verified {len(HUB_MATRIX)} "
        f"connectivity_hub_vnet.yaml feature-toggle scenarios."
    )

    if errors:
        print("\nTemplate validation FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print("Template validation PASSED.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
