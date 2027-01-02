#!/usr/bin/env python3
"""Lightweight, zero-duplication workload blueprint scaffolder for CAF Landing Zones.

Consumes templates/workloads/<workload_type>/ directly as the single source of truth
and generates ready-to-deploy level3/lz-<name>/ and level4/<name>/ folders with
custom naming, region, CIDR prefix, and Hub VNet vs Virtual WAN connectivity.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

BLUEPRINTS: dict[str, dict[str, str]] = {
    "webapp_private": {
        "short": "webapp",
        "cidr_prefix": "10.10",
        "level3_key": "lz_webapp_level3",
        "level4_key": "webapp_demo",
        "spoke_key": "spoke_webapp",
        "level3_rg": "lz_webapp_net",
        "level4_rg": "webapp_demo",
    },
    "ai_landing_zone": {
        "short": "ai",
        "cidr_prefix": "10.20",
        "level3_key": "lz_ai_level3",
        "level4_key": "ai_demo",
        "spoke_key": "spoke_ai",
        "level3_rg": "lz_ai_net",
        "level4_rg": "ai_demo",
    },
    "sap_landing_zone": {
        "short": "sap",
        "cidr_prefix": "10.30",
        "level3_key": "lz_sap_level3",
        "level4_key": "sap_demo",
        "spoke_key": "spoke_sap",
        "level3_rg": "lz_sap_net",
        "level4_rg": "sap_demo",
    },
    "aks_landing_zone": {
        "short": "aks",
        "cidr_prefix": "10.40",
        "level3_key": "lz_aks_level3",
        "level4_key": "aks_demo",
        "spoke_key": "spoke_aks",
        "level3_rg": "lz_aks_net",
        "level4_rg": "aks_demo",
    },
    "data_landing_zone": {
        "short": "data",
        "cidr_prefix": "10.50",
        "level3_key": "lz_data_level3",
        "level4_key": "data_demo",
        "spoke_key": "spoke_data",
        "level3_rg": "lz_data_net",
        "level4_rg": "data_demo",
    },
}


def slugify(value: str) -> tuple[str, str]:
    """Return (hyphen_slug, underscore_slug) validated for Azure/CAF naming."""
    cleaned = re.sub(r"[^a-z0-9-]+", "-", value.strip().lower()).strip("-")
    if not cleaned or not re.match(r"^[a-z][a-z0-9-]{1,20}$", cleaned):
        raise ValueError(
            f"Invalid workload_name '{value}': must match ^[a-z][a-z0-9-]{{1,20}}$."
        )
    return cleaned, cleaned.replace("-", "_")


def replace_peering_with_vwan(
    content: str,
    spoke_key: str,
    hyphen_name: str,
    connectivity_lz_key: str,
    virtual_hub_key: str,
) -> str:
    """Replace vnet_peerings_v1 block with a Virtual WAN virtual_hub_connections block."""
    vwan_block = f"""# Virtual WAN Hub connection to level2 Virtual Hub.
virtual_hub_connections = {{
  {spoke_key}_to_vhub = {{
    name = "{hyphen_name}-to-vhub"
    virtual_hub = {{
      lz_key = "{connectivity_lz_key}"
      key    = "{virtual_hub_key}"
    }}
    vnet = {{
      vnet_key = "{spoke_key}"
    }}
    internet_security_enabled = true
  }}
}}
"""
    pattern = re.compile(
        r"(?:#[^\n]*\n)*vnet_peerings_v1\s*=\s*\{.*\Z",
        re.DOTALL,
    )
    if pattern.search(content):
        return pattern.sub(vwan_block, content)
    return content.rstrip() + "\n\n" + vwan_block


def validate_cidr_prefix(prefix: str) -> None:
    """Validate a two-octet IPv4 prefix (each octet 0-255, no leading zeros)."""
    parts = prefix.split(".")
    if len(parts) != 2 or not all(
        p.isdigit() and str(int(p)) == p and 0 <= int(p) <= 255 for p in parts
    ):
        raise ValueError(
            f"Invalid --cidr-prefix '{prefix}': expected two valid IPv4 octets (0-255, no leading zeros) like '10.60'."
        )


def transform_content(
    content: str,
    filename: str,
    meta: dict[str, str],
    hyphen_name: str,
    under_name: str,
    region: str,
    cidr_prefix: str,
    connectivity_mode: str,
    connectivity_lz_key: str,
    connectivity_tfstate: str,
    virtual_hub_key: str,
) -> str:
    short = meta["short"]
    new_level3_key = f"lz_{under_name}_level3"
    new_level4_key = f"{under_name}_workload"
    new_spoke_key = f"spoke_{under_name}"
    new_level3_rg = f"lz_{under_name}_net"
    new_level3_id_rg = f"lz_{under_name}_id"

    # Single-pass replacement (longest match first) prevents sequential rewrites
    # from mutating already-generated identifiers (e.g. when workload_name="webapp-demo").
    replacements: dict[str, str] = {
        meta["level3_key"]: new_level3_key,
        meta["level4_key"]: new_level4_key,
        meta["spoke_key"]: new_spoke_key,
        meta["level3_rg"]: new_level3_rg,
        f"lz_{short}_id": new_level3_id_rg,
        f"spoke-{short}": f"spoke-{hyphen_name}",
        f"lz-{short}-net": f"lz-{hyphen_name}-net",
        f"lz-{short}-identity": f"lz-{hyphen_name}-identity",
        f"{short}-demo": hyphen_name,
        f"{short}demo": hyphen_name.replace("-", ""),
        "connectivity_hub_vnet_prod.tfstate": connectivity_tfstate,
        "connectivity_hub_vnet.tfstate": connectivity_tfstate,
        "connectivity_hub_vnet": connectivity_lz_key,
    }
    if region != "region1":
        replacements['"region1"'] = f'"{region}"'
    if cidr_prefix != meta["cidr_prefix"]:
        replacements[f'"{meta["cidr_prefix"]}.'] = f'"{cidr_prefix}.'

    pattern = re.compile("|".join(re.escape(k) for k in sorted(replacements, key=len, reverse=True)))
    content = pattern.sub(lambda m: replacements[m.group(0)], content)

    if filename == "networking.tfvars" and connectivity_mode == "vwan":
        content = replace_peering_with_vwan(
            content=content,
            spoke_key=new_spoke_key,
            hyphen_name=hyphen_name,
            connectivity_lz_key=connectivity_lz_key,
            virtual_hub_key=virtual_hub_key,
        )

    return content


def main() -> int:
    parser = argparse.ArgumentParser(description="Scaffold a CAF level3/level4 workload from reference blueprints.")
    parser.add_argument("--landingzones-root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parent.parent)
    parser.add_argument("--workload-type", required=True, choices=sorted(BLUEPRINTS.keys()))
    parser.add_argument("--workload-name", required=True, help="Short slug for the new workload (e.g. payments, crm)")
    parser.add_argument("--output-dir", type=pathlib.Path, required=True, help="Target workloads/ root directory")
    parser.add_argument("--region", default="region1", help="Logical CAF region key (default: region1)")
    parser.add_argument("--cidr-prefix", default=None, help="Two-octet CIDR prefix (e.g. 10.60); defaults to template prefix")
    parser.add_argument("--connectivity-mode", choices=["hub_vnet", "vwan"], default="hub_vnet")
    parser.add_argument(
        "--connectivity-lz-key",
        default=None,
        help="Level 2 connectivity landing zone key (default: connectivity_hub_vnet for hub_vnet, connectivity_virtual_hubs_prod for vwan)",
    )
    parser.add_argument(
        "--connectivity-tfstate",
        default=None,
        help="Level 2 connectivity tfstate filename (default: connectivity_hub_vnet_prod.tfstate for hub_vnet, <connectivity_lz_key>.tfstate for vwan)",
    )
    parser.add_argument("--virtual-hub-key", default="prod", help="Virtual Hub key when connectivity-mode=vwan (default: prod)")
    parser.add_argument("--validate", action="store_true", help="Run scripts/validate_tfvars.py on generated folders")
    args = parser.parse_args()

    meta = BLUEPRINTS[args.workload_type]
    hyphen_name, under_name = slugify(args.workload_name)
    cidr_prefix = args.cidr_prefix or meta["cidr_prefix"]
    validate_cidr_prefix(cidr_prefix)

    connectivity_lz_key = args.connectivity_lz_key or (
        "connectivity_virtual_hubs_prod" if args.connectivity_mode == "vwan" else "connectivity_hub_vnet"
    )
    if args.connectivity_tfstate:
        connectivity_tfstate = args.connectivity_tfstate
    elif args.connectivity_mode == "hub_vnet" and not args.connectivity_lz_key:
        connectivity_tfstate = "connectivity_hub_vnet_prod.tfstate"
    else:
        connectivity_tfstate = f"{connectivity_lz_key}.tfstate"

    src_root = args.landingzones_root / "templates" / "workloads" / args.workload_type
    dst_l3 = args.output_dir / "level3" / f"lz-{hyphen_name}"
    dst_l4 = args.output_dir / "level4" / hyphen_name

    written = 0
    for level, dst_dir in [("level3", dst_l3), ("level4", dst_l4)]:
        src_dir = src_root / level
        dst_dir.mkdir(parents=True, exist_ok=True)
        for src_file in sorted(src_dir.glob("*.tfvars")):
            text = src_file.read_text(encoding="utf-8")
            rendered = transform_content(
                content=text,
                filename=src_file.name,
                meta=meta,
                hyphen_name=hyphen_name,
                under_name=under_name,
                region=args.region,
                cidr_prefix=cidr_prefix,
                connectivity_mode=args.connectivity_mode,
                connectivity_lz_key=connectivity_lz_key,
                connectivity_tfstate=connectivity_tfstate,
                virtual_hub_key=args.virtual_hub_key,
            )
            (dst_dir / src_file.name).write_text(rendered, encoding="utf-8")
            written += 1

    print(
        f"Scaffolded '{args.workload_type}' as '{hyphen_name}' ({args.connectivity_mode}, {cidr_prefix}.x.x, {args.region}): "
        f"{written} files -> {dst_l3} & {dst_l4}"
    )

    if args.validate:
        validator = args.landingzones_root / "scripts" / "validate_tfvars.py"
        cmd = [
            sys.executable,
            str(validator),
            "--landingzones-root",
            str(args.landingzones_root),
            str(dst_l3),
            str(dst_l4),
        ]
        subprocess.run(cmd, check=True)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
