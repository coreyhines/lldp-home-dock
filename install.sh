#!/bin/zsh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
CONF_SRC="${REPO_DIR}/templates/lldp-home-dock.conf"
SCRIPT_SRC="${REPO_DIR}/scripts/lldp-home-dock.sh"
PLIST_SRC="${REPO_DIR}/templates/com.example.lldp-home-dock.plist"

CONF_DST="/usr/local/etc/lldp-home-dock/lldp-home-dock.conf"
SCRIPT_DST="/usr/local/sbin/lldp-home-dock.sh"
PLIST_DST="/Library/LaunchDaemons/com.example.lldp-home-dock.plist"

echo "Installing lldp-home-dock..."
sudo mkdir -p "/usr/local/etc/lldp-home-dock" "/usr/local/sbin"

sudo cp "${CONF_SRC}" "${CONF_DST}"
sudo cp "${SCRIPT_SRC}" "${SCRIPT_DST}"
sudo cp "${PLIST_SRC}" "${PLIST_DST}"

sudo chown root:wheel "${CONF_DST}" "${SCRIPT_DST}" "${PLIST_DST}"
sudo chmod 600 "${CONF_DST}"
sudo chmod 700 "${SCRIPT_DST}"
sudo chmod 644 "${PLIST_DST}"

sudo launchctl bootout system "${PLIST_DST}" 2>/dev/null || true
sudo launchctl bootstrap system "${PLIST_DST}"
sudo launchctl kickstart -k system/com.example.lldp-home-dock

echo
echo "Installed and started."
echo "Edit config: sudo nano ${CONF_DST}"
echo "Restart policy: sudo launchctl kickstart -k system/com.example.lldp-home-dock"
echo "Check log: sudo tail -n 50 /var/log/lldp-home-dock.log"
