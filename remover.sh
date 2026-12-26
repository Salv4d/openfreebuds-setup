#!/usr/bin/env bash
# Removes the app and its autostart entry. Bluetooth pairings are kept.
set -euo pipefail
APP_ID="pw.mmk.OpenFreebuds"
flatpak kill "$APP_ID" 2>/dev/null || true
flatpak uninstall --user -y --delete-data "$APP_ID"
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/$APP_ID.desktop"
echo "OpenFreebuds removido."
