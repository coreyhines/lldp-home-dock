#!/bin/zsh
set -euo pipefail

CONF_DST="/usr/local/etc/lldp-home-dock/lldp-home-dock.conf"
SCRIPT_DST="/usr/local/sbin/lldp-home-dock.sh"
PLIST_DST="/Library/LaunchDaemons/com.example.lldp-home-dock.plist"

echo "Removing lldp-home-dock..."

sudo launchctl bootout system "${PLIST_DST}" 2>/dev/null || true
sudo pkill -f "lldpd.*-u /opt/homebrew/var/run/lldpd.socket" 2>/dev/null || true

sudo rm -f "${PLIST_DST}" "${SCRIPT_DST}" "${CONF_DST}"

echo "Removed."
