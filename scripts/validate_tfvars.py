#!/usr/bin/env python3
"""Offline validator for CAF Terraform .tfvars configuration directories.

Checks:
  1. No unrendered Jinja2 tokens ({{, }}, {%, %}) remain in .tfvars files.
  2. Balanced HCL braces/brackets.
  3. Every top-level variable assigned in *.tfvars is declared in caf_solution/*.tf
     or caf_launchpad/*.tf (catches typos and removed CAF variables offline).
  4. Every landing zone folder has a valid landingzone.tfvars with level (level0..level4),
     key, and backend_type; level3/level4 folders must declare lower-level tfstates.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

VALID_LEVELS = {"level0", "level1", "level2", "level3", "level4"}
VAR_DECL_RE = re.compile(r'^\s*variable\s+"([A-Za-z0-9_-]+)"\s*\{', re.MULTILINE)
TOP_ASSIGN_RE = re.compile(r'^([A-Za-z_][A-Za-z0-9_-]*)\s*=')
JINJA_RE = re.compile(r'(\{\{|\}\}|\{%|%\})')


def load_declared_variables(tf_dir: pathlib.Path) -> set[str]:
    declared: set[str] = set()
    for tf_file in sorted(tf_dir.glob("*.tf")):
        text = tf_file.read_text(encoding="utf-8", errors="replace")
        declared.update(VAR_DECL_RE.findall(text))
    return declared


def strip_comments_and_strings(text: str) -> list[tuple[int, str]]:
    """Return lines with comments stripped (respecting quoted strings)."""
    result: list[tuple[int, str]] = []
    in_block_comment = False
    for idx, raw_line in enumerate(text.splitlines(), start=1):
        out: list[str] = []
        in_string = False
        escaped = False
        i = 0
        n = len(raw_line)
        while i < n:
            ch = raw_line[i]
            nxt = raw_line[i + 1] if i + 1 < n else ""
            if in_block_comment:
                if ch == "*" and nxt == "/":
                    in_block_comment = False
                    i += 2
                else:
                    i += 1
                continue
            if in_string:
                out.append(ch)
                if escaped:
                    escaped = False
                elif ch == "\\":
                    escaped = True
                elif ch == '"':
                    in_string = False
                i += 1
                continue
            if ch == '"':
                in_string = True
                out.append(ch)
                i += 1
            elif ch == "/" and nxt == "*":
                in_block_comment = True
                i += 2
            elif ch == "#" or (ch == "/" and nxt == "/"):
                break
            else:
                out.append(ch)
                i += 1
        line = "".join(out)
        if line.strip():
            result.append((idx, line))
    return result


def check_file(
    tfvars_path: pathlib.Path,
    allowed_vars: set[str],
    errors: list[str],
) -> None:
    text = tfvars_path.read_text(encoding="utf-8", errors="replace")

    # 1. Unrendered Jinja2 tokens
    for m in JINJA_RE.finditer(text):
        line_no = text.count("\n", 0, m.start()) + 1
        errors.append(f"{tfvars_path}:{line_no}: unrendered Jinja2 token '{m.group(1)}'")

    # 2 & 3. Brace balance + top-level variable names
    brace_depth = 0
    bracket_depth = 0
    for line_no, line in strip_comments_and_strings(text):
        if brace_depth == 0 and bracket_depth == 0:
            m = TOP_ASSIGN_RE.match(line)
            if m:
                var_name = m.group(1)
                if var_name not in allowed_vars:
                    errors.append(
                        f"{tfvars_path}:{line_no}: undeclared CAF variable '{var_name}'"
                    )
        # Strip quoted strings before counting braces/brackets
        cleaned = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
        # Remove inline comments after quotes stripped
        cleaned = re.split(r'#|//', cleaned, maxsplit=1)[0]
        brace_depth += cleaned.count("{") - cleaned.count("}")
        bracket_depth += cleaned.count("[") - cleaned.count("]")
        if brace_depth < 0 or bracket_depth < 0:
            errors.append(f"{tfvars_path}:{line_no}: unmatched closing brace/bracket")
            break

    if brace_depth != 0:
        errors.append(f"{tfvars_path}: unbalanced '{{}}' braces (depth={brace_depth})")
    if bracket_depth != 0:
        errors.append(f"{tfvars_path}: unbalanced '[]' brackets (depth={bracket_depth})")


def check_landingzone_contract(lz_dir: pathlib.Path, errors: list[str]) -> str | None:
    lz_file = lz_dir / "landingzone.tfvars"
    if not lz_file.is_file():
        return None
    text = lz_file.read_text(encoding="utf-8", errors="replace")
    level_match = re.search(r'^\s*level\s*=\s*"([^"]+)"', text, re.MULTILINE)
    key_match = re.search(r'^\s*key\s*=\s*"([^"]+)"', text, re.MULTILINE)
    backend_match = re.search(r'^\s*backend_type\s*=\s*"([^"]+)"', text, re.MULTILINE)

    if not level_match:
        errors.append(f"{lz_file}: missing 'level' attribute in landingzone block")
        return None
    level = level_match.group(1)
    if level not in VALID_LEVELS:
        errors.append(f"{lz_file}: invalid level '{level}' (expected one of {sorted(VALID_LEVELS)})")
    if not key_match:
        errors.append(f"{lz_file}: missing 'key' attribute in landingzone block")
    if not backend_match:
        errors.append(f"{lz_file}: missing 'backend_type' attribute in landingzone block")
    if level in {"level3", "level4"} and "tfstates" not in text:
        errors.append(f"{lz_file}: {level} landing zone should declare 'tfstates' for lower-level chaining")
    return level


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate CAF .tfvars configurations offline")
    parser.add_argument(
        "--landingzones-root",
        type=pathlib.Path,
        required=True,
        help="Path to caf-terraform-landingzones repository root",
    )
    parser.add_argument(
        "targets",
        nargs="+",
        type=pathlib.Path,
        help="Directories containing .tfvars files to validate",
    )
    args = parser.parse_args()

    solution_vars = load_declared_variables(args.landingzones_root / "caf_solution")
    launchpad_vars = load_declared_variables(args.landingzones_root / "caf_launchpad")
    if not solution_vars or not launchpad_vars:
        print("ERROR: Could not load variable declarations from caf_solution/ or caf_launchpad/", file=sys.stderr)
        return 2

    errors: list[str] = []
    checked_files = 0
    checked_dirs: set[pathlib.Path] = set()

    for target in args.targets:
        if not target.exists():
            continue
        for tfvars_file in sorted(target.rglob("*.tfvars")):
            lz_dir = tfvars_file.parent
            if lz_dir not in checked_dirs:
                checked_dirs.add(lz_dir)
                check_landingzone_contract(lz_dir, errors)

            # Determine if this folder targets caf_launchpad (level0/launchpad) or caf_solution
            lz_file = lz_dir / "landingzone.tfvars"
            is_launchpad = False
            if lz_file.is_file():
                lz_text = lz_file.read_text(encoding="utf-8", errors="replace")
                if re.search(r'level\s*=\s*"level0"', lz_text) and "launchpad" in str(lz_dir).lower():
                    is_launchpad = True

            allowed = launchpad_vars if is_launchpad else solution_vars
            check_file(tfvars_file, allowed, errors)
            checked_files += 1

    print(f"Validated {checked_files} .tfvars file(s) across {len(checked_dirs)} folder(s) "
          f"(caf_solution={len(solution_vars)} vars, caf_launchpad={len(launchpad_vars)} vars).")

    if errors:
        print("\nValidation FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print("Validation PASSED.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
