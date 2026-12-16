#!/bin/sh
#
# reload_pac_macos.sh - force macOS to reload its proxy auto-config (PAC)
# settings on every active network service that uses one.
#
# The automatic proxy state is bounced (off -> on) for each matching
# service, which makes macOS re-read the .pac file. Useful after editing
# a locally hosted PAC file, without touching anything by hand in System
# Settings or reconnecting.
#
# Usage:
#   scripts/reload_pac_macos.sh
#
# To run it from anywhere, symlink it onto your PATH, e.g.:
#   ln -s "$(pwd)/scripts/reload_pac_macos.sh" /usr/local/bin/reload-pac

set -u

if ! command -v networksetup >/dev/null 2>&1; then
    echo "error: networksetup not found; this script is macOS-only" >&2
    exit 1
fi

# -listallnetworkservices prints a header line, then one service per
# line; disabled services are prefixed with '*'.
raw="$(networksetup -listallnetworkservices)" || {
    echo "error: failed to list network services" >&2
    exit 1
}
services="$(printf '%s\n' "$raw" | awk 'NR > 1 && $0 !~ /^\*/')"

status=0
found=0

# The loop reads from a heredoc instead of a pipe so that changes to
# status/found are still visible after the loop.
while IFS= read -r service; do
    [ -n "$service" ] || continue

    # Only touch services that currently have the automatic proxy on.
    networksetup -getautoproxyurl "$service" | grep -q '^Enabled: Yes' || continue
    found=1

    printf 'Reloading PAC for: %s\n' "$service"
    if networksetup -setautoproxystate "$service" off &&
        sleep 2 &&
        networksetup -setautoproxystate "$service" on
    then
        :
    else
        printf 'error: could not toggle automatic proxy for %s; it may have been left disabled\n' "$service" >&2
        status=1
    fi
done <<EOF
$services
EOF

if [ "$found" -eq 0 ]; then
    echo "No active network services have an automatic proxy enabled."
fi

exit "$status"
