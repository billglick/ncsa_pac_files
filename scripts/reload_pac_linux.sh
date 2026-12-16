#!/bin/sh
#
# reload_pac_linux.sh - force GNOME to reload its proxy auto-config (PAC)
# settings.
#
# The system proxy mode is bounced (auto -> none -> auto), which makes
# GNOME and applications that follow the system proxy (via GIO, e.g.
# Firefox and Chromium) re-read the .pac file. Useful after the PAC file
# served to this machine changes.
#
# Targets GNOME (gsettings). On other desktops (KDE, XFCE, ...) proxy
# settings are stored elsewhere and applications usually need a restart
# to pick up changes.
#
# Usage:
#   scripts/reload_pac_linux.sh

set -u

SCHEMA=org.gnome.system.proxy

if ! command -v gsettings >/dev/null 2>&1; then
    echo "error: gsettings not found; this script targets GNOME-based desktops" >&2
    exit 1
fi

# gsettings prints its own error (e.g. schema missing, no session bus)
# if this fails, so stderr is not hidden here.
if ! gsettings get "$SCHEMA" mode >/dev/null; then
    echo "error: could not read $SCHEMA; is this a GNOME desktop?" >&2
    exit 1
fi

# gsettings prints string values with surrounding single quotes.
mode="$(gsettings get "$SCHEMA" mode)"

if [ "$mode" != "'auto'" ]; then
    echo "System proxy mode is $mode (not 'auto'); nothing to reload."
    exit 0
fi

url="$(gsettings get "$SCHEMA" autoconfig-url)"
printf 'Reloading PAC for GNOME (autoconfig-url: %s)\n' "$url"

if ! gsettings set "$SCHEMA" mode 'none'; then
    echo "error: could not turn off the automatic proxy; no changes were made" >&2
    exit 1
fi

sleep 2

if ! gsettings set "$SCHEMA" mode 'auto'; then
    echo "error: could not re-enable the automatic proxy; re-enable it in Settings > Network > Network Proxy" >&2
    exit 1
fi

echo "Reloaded PAC for GNOME."
