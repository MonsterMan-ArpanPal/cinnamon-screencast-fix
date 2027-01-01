#!/bin/bash
# Check that the screen sharing fix is installed and active.
# Run with: ./check-screencast.sh
# Or straight from GitHub:
#   curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/check-screencast.sh | bash
# Options:
#   --no-stream   skip the direct Muffin ScreenCast stream test

set -uo pipefail

SELF="${BASH_SOURCE[0]:-}"
if [ -n "$SELF" ] && [ -f "$SELF" ]; then
  HERE="$(cd "$(dirname "$SELF")" && pwd)"
else
  HERE=""
fi
RAW_BASE="https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main"
TMP_DIR=""
cleanup() { [ -n "$TMP_DIR" ] && rm -rf "$TMP_DIR"; }
trap cleanup EXIT
EXPECTED_MUFFIN="6.8.9+mint27+screencast8"
EXPECTED_PORTAL="1.2.4+mint27+screencast6"
MUFFIN_PKGS=(muffin muffin-common libmuffin0 gir1.2-meta-muffin-0.0)
RUN_STREAM=1
failed=0

for arg in "$@"; do
  case "$arg" in
    --no-stream) RUN_STREAM=0 ;;
    -h|--help)
      if [ -n "$SELF" ] && [ -f "$SELF" ]; then
        sed -n '2,8p' "$SELF" | sed 's/^# \{0,1\}//'
      else
        echo "Check that the screen sharing fix is installed and active."
        echo "Options: --no-stream  skip the direct Muffin ScreenCast stream test"
      fi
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
  TEST_SCRIPT=""
  if [ -n "$HERE" ] && [ -f "$HERE/test-muffin-screencast.py" ]; then
    TEST_SCRIPT="$HERE/test-muffin-screencast.py"
  else
    command -v curl >/dev/null 2>&1 || bad "curl is needed to download test-muffin-screencast.py"
    if command -v curl >/dev/null 2>&1; then
      TMP_DIR="$(mktemp -d)"
      TEST_SCRIPT="$TMP_DIR/test-muffin-screencast.py"
      curl -fsSL "$RAW_BASE/test-muffin-screencast.py" -o "$TEST_SCRIPT" \
        || { TEST_SCRIPT=""; bad "Cannot download test-muffin-screencast.py"; }
    fi
  fi
  if [ -n "$TEST_SCRIPT" ]; then
    if python3 "$TEST_SCRIPT"; then
      pass "Muffin ScreenCast stream test"
    else
      bad "Muffin ScreenCast stream test failed"
    fi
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
