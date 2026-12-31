#!/bin/bash
# Check whether the ScreenCast portal fix is active in this session.

echo "== session"
echo "XDG_SESSION_TYPE=$XDG_SESSION_TYPE"
echo "XDG_CURRENT_DESKTOP=$XDG_CURRENT_DESKTOP"

echo "== installed packages"
dpkg-query -W -f='${Package} ${Version}\n' \
  muffin muffin-common libmuffin0 gir1.2-meta-muffin-0.0 \
  xdg-desktop-portal-xapp xdg-desktop-portal

echo "== Muffin ScreenCast service (needs a fresh login)"
timeout 5 gdbus call --session \
  --dest org.cinnamon.Muffin.ScreenCast \
  --object-path /org/cinnamon/Muffin/ScreenCast \
  --method org.freedesktop.DBus.Properties.Get \
  org.cinnamon.Muffin.ScreenCast Version

echo "== portal ScreenCast interface"
timeout 5 gdbus call --session \
  --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.DBus.Properties.Get \
  org.freedesktop.portal.ScreenCast version

echo "== portal log (last errors)"
journalctl --user -u xdg-desktop-portal.service -n 10 --no-pager 2>/dev/null | tail -10
