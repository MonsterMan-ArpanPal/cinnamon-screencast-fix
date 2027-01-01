#!/bin/bash
# Check that the screen sharing fix is installed and active.
# Run with: ./check-screencast.sh
# Options:
#   --no-stream   skip the direct Muffin ScreenCast stream test

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXPECTED_MUFFIN="6.8.9+screencast7"
EXPECTED_PORTAL="1.2.4+screencast5"
MUFFIN_PKGS=(muffin muffin-common libmuffin0 gir1.2-meta-muffin-0.0)
RUN_STREAM=1
failed=0

for arg in "$@"; do
  case "$arg" in
    --no-stream) RUN_STREAM=0 ;;
    -h|--help)
      sed -n '2,6p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

section() { printf '\n== %s\n' "$*"; }
pass() { printf '  PASS  %s\n' "$*"; }
bad() { printf '  FAIL  %s\n' "$*"; failed=1; }

section "System"
. /etc/os-release
if [ "${ID:-}" = "linuxmint" ] && [ "${VERSION_ID:-}" = "27" ]; then
  pass "Linux Mint 27"
else
  bad "Expected Linux Mint 27, found ${PRETTY_NAME:-unknown}"
fi
if [ "$(dpkg --print-architecture)" = "amd64" ]; then
  pass "amd64 architecture"
else
  bad "Expected amd64, found $(dpkg --print-architecture)"
fi
if [ "${XDG_SESSION_TYPE:-}" = "wayland" ]; then
  pass "Wayland session"
else
  bad "Expected a Wayland session, found '${XDG_SESSION_TYPE:-unset}'"
fi
case "${XDG_CURRENT_DESKTOP:-}" in
  *Cinnamon*|*X-Cinnamon*) pass "Cinnamon desktop" ;;
  *) bad "Expected Cinnamon desktop, found '${XDG_CURRENT_DESKTOP:-unset}'" ;;
esac

section "Installed packages"
for p in "${MUFFIN_PKGS[@]}"; do
  got="$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null || true)"
  if [ "$got" = "$EXPECTED_MUFFIN" ]; then
    pass "$p $got"
  else
    bad "$p: expected $EXPECTED_MUFFIN, found ${got:-not installed}"
  fi
done
got="$(dpkg-query -W -f='${Version}' xdg-desktop-portal-xapp 2>/dev/null || true)"
if [ "$got" = "$EXPECTED_PORTAL" ]; then
  pass "xdg-desktop-portal-xapp $got"
else
  bad "xdg-desktop-portal-xapp: expected $EXPECTED_PORTAL, found ${got:-not installed}"
fi

section "Portal files and services"
PORTAL_FILE="/usr/share/xdg-desktop-portal/portals/xapp-screencast.portal"
if [ -f "$PORTAL_FILE" ]; then
  pass "ScreenCast backend file is installed"
else
  bad "Missing $PORTAL_FILE"
fi
if pgrep -x pipewire >/dev/null 2>&1; then
  pass "PipeWire is running"
else
  bad "PipeWire is not running"
fi
if systemctl --user is-active --quiet xdg-desktop-portal-xapp.service 2>/dev/null; then
  pass "xdg-desktop-portal-xapp service is active"
else
  bad "xdg-desktop-portal-xapp service is not active"
fi
if systemctl --user is-active --quiet xdg-desktop-portal.service 2>/dev/null; then
  pass "xdg-desktop-portal service is active"
else
  bad "xdg-desktop-portal service is not active"
fi

section "D-Bus services"
muffin_ver="$(timeout 5 gdbus call --session \
  --dest org.cinnamon.Muffin.ScreenCast \
  --object-path /org/cinnamon/Muffin/ScreenCast \
  --method org.freedesktop.DBus.Properties.Get \
  org.cinnamon.Muffin.ScreenCast Version 2>/dev/null || true)"
if [ -n "$muffin_ver" ]; then
  pass "Muffin ScreenCast service Version: $muffin_ver"
else
  bad "Muffin ScreenCast service not available. Log out and log in again."
fi
portal_ver="$(timeout 5 gdbus call --session \
  --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.DBus.Properties.Get \
  org.freedesktop.portal.ScreenCast version 2>/dev/null || true)"
if [ -n "$portal_ver" ]; then
  pass "Portal ScreenCast interface version: $portal_ver"
else
  bad "Portal ScreenCast interface not available."
fi

if [ "$RUN_STREAM" -eq 1 ]; then
  section "Direct stream test"
  if python3 "$HERE/test-muffin-screencast.py"; then
    pass "Muffin ScreenCast stream test"
  else
    bad "Muffin ScreenCast stream test failed"
  fi
fi

section "Result"
if [ "$failed" -ne 0 ]; then
  echo "FAIL: One or more checks failed. See the FAIL lines above."
  echo "If the Muffin ScreenCast service is missing, log out and log in again."
  exit 1
fi
echo "PASS: The screen sharing fix is installed and active."
echo "For the full test, share a window in Google Meet (see README.md)."
