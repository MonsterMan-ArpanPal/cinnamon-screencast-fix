#!/bin/bash
# Put the stock Linux Mint 27 packages back and remove the screen sharing fix.
# Run with: sudo ./revert.sh
# Or straight from GitHub:
#   curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/revert.sh | sudo bash

set -uo pipefail

STATE_DIR="/var/lib/cinnamon-screencast-fix"
STATE_FILE="$STATE_DIR/stock-versions"
PKGS=(muffin muffin-common libmuffin0 gir1.2-meta-muffin-0.0 xdg-desktop-portal-xapp)

fail() { echo "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fail "Run this script with sudo: sudo ./revert.sh"

# Highest version that comes from the Mint/Ubuntu repositories (never our build).
stock_version() {
  apt-cache madison "$1" 2>/dev/null \
    | awk -F'|' '{gsub(/[[:space:]]/, "", $2); print $2}' \
    | grep -v '+screencast' | sort -V | tail -n 1
}

# Use the versions saved by install.sh when they exist.
# Otherwise find the current stock versions in the apt repositories.
specs=()
if [ -f "$STATE_FILE" ]; then
  while read -r p v; do
    specs+=("$p=$v")
  done < "$STATE_FILE"
else
  for p in "${PKGS[@]}"; do
    v="$(stock_version "$p")"
    if [ -z "$v" ]; then
      echo "No stock version found for $p. Running apt-get update..."
      apt-get update -q
      v="$(stock_version "$p")"
    fi
    [ -n "$v" ] || fail "Cannot find the stock Mint version of $p."
    specs+=("$p=$v")
  done
fi

echo "Installing stock Mint packages:"
printf '  %s\n' "${specs[@]}"

if ! DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades "${specs[@]}"; then
  fail "Revert failed. The installed packages were not removed. Fix the apt error above and run this script again."
fi

rm -rf "$STATE_DIR"

# Restart the portal for the user who ran sudo (best effort).
if [ -n "${SUDO_USER:-}" ]; then
  uid="$(id -u "$SUDO_USER")"
  runuser -u "$SUDO_USER" -- env \
    XDG_RUNTIME_DIR="/run/user/$uid" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
    systemctl --user restart xdg-desktop-portal-xapp.service xdg-desktop-portal.service \
    >/dev/null 2>&1 || true
fi

cat <<EOF

Done. The stock Linux Mint packages are back.
- Log out and back in to load the stock Muffin.
- Check it with: ./check-screencast.sh
EOF
