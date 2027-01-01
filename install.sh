#!/bin/bash
# Install the Cinnamon screen sharing fix on Linux Mint 27 (amd64).
# If anything fails, the script puts the stock Linux Mint packages back.
# Run with: sudo ./install.sh
# Or straight from GitHub:
#   curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/install.sh | sudo bash

set -uo pipefail

SELF="${BASH_SOURCE[0]:-}"
if [ -n "$SELF" ] && [ -f "$SELF" ]; then
  HERE="$(cd "$(dirname "$SELF")" && pwd)"
else
  HERE=""
fi
REPO_ARCHIVE="https://github.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/archive/refs/heads/main.tar.gz"
TMP_DIR=""
cleanup() { [ -n "$TMP_DIR" ] && rm -rf "$TMP_DIR"; }
trap cleanup EXIT
OLD_STATE_DIR="/var/lib/cinnamon-screencast-fix"

PKGS=(muffin muffin-common libmuffin0 gir1.2-meta-muffin-0.0 xdg-desktop-portal-xapp)
DEBS=(
  muffin_6.8.9+mint27+screencast8_amd64.deb
  muffin-common_6.8.9+mint27+screencast8_all.deb
  libmuffin0_6.8.9+mint27+screencast8_amd64.deb
  gir1.2-meta-muffin-0.0_6.8.9+mint27+screencast8_amd64.deb
  xdg-desktop-portal-xapp_1.2.4+mint27+screencast6_amd64.deb
)

fail() { echo "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fail "Run this script with sudo: sudo ./install.sh"

# --- System checks ---
. /etc/os-release
if [ "${ID:-}" != "linuxmint" ] || [ "${VERSION_ID:-}" != "27" ]; then
  fail "This fix is for Linux Mint 27 only. Found: ${PRETTY_NAME:-unknown}."
fi
[ "$(dpkg --print-architecture)" = "amd64" ] || fail "This fix is for amd64 (x86_64) only."

# When run from a copy-pasted command, download the package files from GitHub.
if [ -z "$HERE" ] || [ ! -d "$HERE/debs" ]; then
  command -v curl >/dev/null 2>&1 || fail "curl is needed to download the packages."
  TMP_DIR="$(mktemp -d)" || fail "Cannot create a temp folder."
  echo "Downloading the screen sharing fix from GitHub..."
  curl -fsSL "$REPO_ARCHIVE" | tar -xz -C "$TMP_DIR" \
    || fail "Download failed. Check your internet connection and try again."
  HERE="$(find "$TMP_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  [ -n "$HERE" ] || fail "Download failed: the archive is empty."
fi

for f in "${DEBS[@]}"; do
  [ -f "$HERE/debs/$f" ] || fail "Missing package file: debs/$f"
done

# Highest version that comes from the Mint/Ubuntu repositories (never our build).
stock_version() {
  apt-cache madison "$1" 2>/dev/null \
    | awk -F'|' '{gsub(/[[:space:]]/, "", $2); print $2}' \
    | grep -v '+screencast' | sort -V | tail -n 1
}

# Put the current stock Mint packages back.
restore_stock() {
  local specs=() p v
  for p in "${PKGS[@]}"; do
    v="$(stock_version "$p")"
    if [ -z "$v" ]; then
      apt-get update -q
      v="$(stock_version "$p")"
    fi
    [ -n "$v" ] || return 1
    specs+=("$p=$v")
  done
  DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades "${specs[@]}"
}

# --- Install ---
deb_paths=()
for f in "${DEBS[@]}"; do
  p="$(dpkg-deb -f "$HERE/debs/$f" Package)"
  want="$(dpkg-deb -f "$HERE/debs/$f" Version)"
  got="$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null || true)"
  # Never downgrade a newer stock Mint package. Only replace the old local fix.
  if [ -n "$got" ] && dpkg --compare-versions "$got" gt "$want"; then
    case "$got" in
      *+screencast*) ;;
      *) fail "Installed $p $got is newer than this temporary fix ($want). Installation stopped so your newer Mint packages are not downgraded." ;;
    esac
  fi
  deb_paths+=("$HERE/debs/$f")
done

echo "Installing the temporary screen sharing fix..."
if ! DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades "${deb_paths[@]}"; then
  echo "Install failed. Rolling back to the stock Mint packages..." >&2
  if restore_stock; then
    fail "Install failed. The stock Mint packages are back. Nothing was changed."
  else
    fail "Install failed and rollback failed. Run 'sudo apt-get -f install', then 'sudo ./revert.sh'."
  fi
fi

# --- Check what is installed ---
for f in "${DEBS[@]}"; do
  p="$(dpkg-deb -f "$HERE/debs/$f" Package)"
  want="$(dpkg-deb -f "$HERE/debs/$f" Version)"
  got="$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null || true)"
  if [ "$got" != "$want" ]; then
    echo "Check failed for $p: expected $want, got ${got:-not installed}" >&2
    echo "Rolling back to the stock Mint packages..." >&2
    restore_stock || echo "Rollback failed. Run 'sudo ./revert.sh'." >&2
    fail "Install check failed."
  fi
done

# Remove the old state folder from earlier versions of this fix.
rm -rf "$OLD_STATE_DIR"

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

Done. The temporary screen sharing fix is installed.
- Log out and back in. Muffin only loads the fix after a new login.
- Check it with: ./check-screencast.sh
- Go back to stock Mint at any time with: sudo ./revert.sh
- A newer Mint package will replace this fix automatically. Do not hold it.
EOF
