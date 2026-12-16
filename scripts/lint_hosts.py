#!/usr/bin/env python3
"""Lint hosts(5)-style files (e.g. hosts.internal).

Errors (cause a non-zero exit):
  - malformed entries: invalid IP address, missing hostnames,
    hostnames that are not valid RFC 1123 names
  - trailing whitespace
  - exact duplicate entries
  - missing newline at end of file

Warnings (informational only):
  - a hostname that maps to more than one distinct IP
  - entries that are not in ascending IP order
  - CR characters (LF-only line endings expected)

Usage:
  lint_hosts.py [FILE ...]

Without arguments, every non-hidden file matching 'hosts*' in the
repository root is checked.
"""

from __future__ import annotations

import ipaddress
import re
import sys
from pathlib import Path

# An RFC 1123 hostname: dot-separated labels of 1-63 characters
# ([A-Za-z0-9-], no leading/trailing hyphen).
LABEL = r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?"
HOSTNAME_RE = re.compile(rf"^{LABEL}(?:\.{LABEL})*$")
MAX_HOSTNAME_LEN = 253


def is_valid_hostname(name: str) -> bool:
    return len(name) <= MAX_HOSTNAME_LEN and HOSTNAME_RE.match(name) is not None


def find_hosts_files(root: Path) -> list[Path]:
    files = []
    for path in sorted(root.glob("**/hosts*")):
        if not path.is_file():
            continue
        rel = path.relative_to(root)
        if any(part.startswith(".") for part in rel.parts):
            continue  # skip .git and other hidden directories
        if "node_modules" in rel.parts:
            continue
        files.append(rel)
    return files


def lint_file(path: Path) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []

    data = path.read_bytes()
    if data and not data.endswith(b"\n"):
        errors.append(f"{path}: missing newline at end of file")
    if b"\r" in data:
        warnings.append(f"{path}: CR characters found; expected LF-only line endings")

    seen: set[tuple[str, str]] = set()
    hostname_ips: dict[str, set[str]] = {}
    last_sort_key = None

    for lineno, raw in enumerate(data.decode("utf-8", errors="replace").split("\n"), 1):
        if raw != raw.rstrip(" \t"):
            errors.append(f"{path}:{lineno}: trailing whitespace")

        entry = raw.split("#", 1)[0].strip()
        if not entry:
            continue

        fields = entry.split()
        ip_text, names = fields[0], fields[1:]

        try:
            ip = ipaddress.ip_address(ip_text)
        except ValueError:
            errors.append(f"{path}:{lineno}: invalid IP address '{ip_text}'")
            continue

        if not names:
            errors.append(f"{path}:{lineno}: entry for {ip_text} has no hostname")
            continue

        for name in names:
            if not is_valid_hostname(name):
                errors.append(f"{path}:{lineno}: invalid hostname '{name}'")
            key = (str(ip), name)
            if key in seen:
                errors.append(f"{path}:{lineno}: duplicate entry '{ip} {name}'")
            seen.add(key)
            hostname_ips.setdefault(name, set()).add(str(ip))

        # IPv4 entries sort before IPv6 entries; within a version, by address.
        sort_key = (ip.version, ip)
        if last_sort_key is not None and sort_key < last_sort_key:
            warnings.append(f"{path}:{lineno}: entry {ip} is out of ascending IP order")
        last_sort_key = sort_key

    for name, ips in sorted(hostname_ips.items()):
        if len(ips) > 1:
            ips_sorted = ", ".join(sorted(ips, key=ipaddress.ip_address))
            warnings.append(f"{path}: hostname '{name}' maps to multiple IPs: {ips_sorted}")

    return errors, warnings


def main(argv: list[str]) -> int:
    root = Path(__file__).resolve().parent.parent

    if argv[1:]:
        paths = [Path(arg) for arg in argv[1:]]
    else:
        paths = find_hosts_files(root)
        if not paths:
            print("lint_hosts: no hosts files found", file=sys.stderr)
            return 1

    failed = False
    for path in paths:
        errors, warnings = lint_file(path)
        for warning in warnings:
            print(f"warning: {warning}")
        for error in errors:
            print(f"error: {error}", file=sys.stderr)
        status = "FAIL" if errors else "OK"
        print(f"{path}: {status} ({len(errors)} errors, {len(warnings)} warnings)")
        failed = failed or bool(errors)

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
