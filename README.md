# Cinnamon Screen Sharing Fix for Linux Mint 27 (Wayland)

This fix makes screen sharing work on **Linux Mint 27 Cinnamon Wayland**.
You can share your whole screen or one window in Google Meet, Chrome, Brave,
Discord and other apps that use the ScreenCast portal.

It installs two small rebuilds of Mint packages:

- **Muffin** (the window manager) with the Muffin ScreenCast service turned on.
- **xdg-desktop-portal-xapp** (the portal backend) with a ScreenCast backend
  that uses the Muffin ScreenCast service.

You can go back to the stock Mint packages at any time. Nothing else on your
computer is changed. No config files, no network settings, no kernel changes,
no extra services, no new apt repositories.

---

## 1. Install

**Requirements**

- Linux Mint 27 Cinnamon, **Wayland** session
- 64-bit (amd64) computer
- An internet connection is not needed for the install. The stock Mint
  packages are already in your apt cache. **Keep the internet on** if you can,
  so `apt` can solve dependencies.

**Steps**

1. Open a terminal in this folder.
2. Run the install script:

   ```bash
   sudo ./install.sh
   ```

3. **Log out and log back in.** Muffin only loads the fix after a new login.
4. Run the check script (see below).

**What the script does**

- It checks that you are on Linux Mint 27, amd64.
- It saves the versions of the stock Mint packages in
  `/var/lib/cinnamon-screencast-fix/stock-versions`. This is used for revert.
- It installs the 5 packages in `debs/` with `apt`.
- It checks that the right versions are installed.
- **If the install fails or the version check fails, it puts the stock Mint
  packages back automatically.** Then your system is unchanged.

---

## 2. Check

After you log out and log in again, open a terminal in this folder and run:

```bash
./check-screencast.sh
```

You should see:

| Item | Good result |
| --- | --- |
| `muffin` | `6.8.9+screencast6` |
| `muffin-common` | `6.8.9+screencast6` |
| `libmuffin0` | `6.8.9+screencast6` |
| `gir1.2-meta-muffin-0.0` | `6.8.9+screencast6` |
| `xdg-desktop-portal-xapp` | `1.2.4+screencast2` |
| `XDG_SESSION_TYPE` | `wayland` |
| Muffin ScreenCast `Version` | a number (for example `3`) |
| Portal ScreenCast `version` | a number (for example `3`) |

If the Muffin ScreenCast line says it is not available, log out and log in
again. The old Muffin is still in memory until you log in again.

Optional direct test of the Muffin ScreenCast service (no dialog):

```bash
python3 test-muffin-screencast.py
```

It should print `PipeWireStreamAdded node id:` and `Node in PipeWire graph: yes`.

**Real test**

1. Open Google Meet in Chrome or Brave and start a meeting.
2. Click **Present** / **Share**.
3. Pick **Entire screen** or **Window** in the portal dialog.
4. Click **Share**.

Good result: the portal picker shows **once** after Meet's Share button, and
the video is smooth at 100% and 125% display scale.

Note: Chrome shows its own picker first on the first share. That is normal
Chrome behavior and not part of this fix.

---

## 3. Revert to the stock system (undo the fix)

Run this at any time:

```bash
sudo ./revert.sh
```

Then log out and log back in.

The script puts the stock Linux Mint 27 packages back:

- `muffin=6.8.9+mint27`
- `muffin-common=6.8.9+mint27`
- `libmuffin0=6.8.9+mint27`
- `gir1.2-meta-muffin-0.0=6.8.9+mint27`
- `xdg-desktop-portal-xapp=1.2.4+mint27`

It uses the exact versions saved at install time. If the saved file is missing,
it finds the current stock versions from the apt repositories. It works even
after Mint publishes newer stock packages. It also removes
`/var/lib/cinnamon-screencast-fix`.

Check the result with `./check-screencast.sh`. The versions will be
`6.8.9+mint27` and `1.2.4+mint27` again.

You can also do the revert by hand, without the script:

```bash
sudo apt install --allow-downgrades \
  muffin=6.8.9+mint27 \
  muffin-common=6.8.9+mint27 \
  libmuffin0=6.8.9+mint27 \
  gir1.2-meta-muffin-0.0=6.8.9+mint27 \
  xdg-desktop-portal-xapp=1.2.4+mint27
```

If Mint has newer stock versions at that time, use the version shown by
`apt-cache madison muffin`.

---

## 4. If the desktop does not start (recovery)

The fix does not touch the login screen, the kernel, the network or your user
files. But if the Cinnamon session has a problem after the install, you can
still revert.

**Use the X11 session.** This is the easiest way.

1. At the login screen, click the session icon (small circle or gear, next to
   your name).
2. Choose **Cinnamon** (the X11 session, not "Cinnamon (Wayland)").
3. Log in.
4. Open a terminal in this folder and run:

   ```bash
   sudo ./revert.sh
   ```

5. Log out. Pick **Cinnamon (Wayland)** again.

Yes, X11 still works for this. The packages are system-wide, so the X11
session also contains the changed files, but X11 Cinnamon starts normally and
lets you run the revert. On X11, screen sharing does not use this portal path,
so the stock packages are the right choice there.

**If X11 does not work either:**

1. Press `Ctrl+Alt+F3` to switch to a text console (TTY).
2. Log in with your user name and password.
3. Go to this folder and run:

   ```bash
   sudo ./revert.sh
   ```

4. Run `sudo reboot`.

**Without the scripts:**

```bash
sudo apt install --allow-downgrades \
  muffin=6.8.9+mint27 muffin-common=6.8.9+mint27 libmuffin0=6.8.9+mint27 \
  gir1.2-meta-muffin-0.0=6.8.9+mint27 xdg-desktop-portal-xapp=1.2.4+mint27
```

---

## 5. What this fix changes

Only two packages are changed. Their version numbers get a `+screencastN`
suffix, so it is easy to see what is installed.

### Muffin 6.8.9 -> 6.8.9+screencast6

This build is for the normal 100% scale. The fractional scaling screen cast
changes from `+screencast3` to `+screencast5` were removed.

1. **`debian/rules`**: build with `-Dremote_desktop=true`. This turns on the
   D-Bus service `org.cinnamon.Muffin.ScreenCast`. This service does the real
   screen capture (PipeWire) inside Cinnamon.
2. **`src/backends/native/meta-renderer-native.c`**: backport of Muffin PR #948.
   Fixes a leak of DMA-BUF buffers (`CoglFramebuffer`). Without it, Cinnamon
   memory grows during screen sharing until it runs out of memory.
3. **`src/wayland/meta-window-wayland.c`**: backport of upstream commit
   `e62dadc` ("Don't repeat a configure the client already acknowledged").
   Fixes an endless configure loop that used 100% of one CPU core with
   maximized Chromium/Electron windows on Wayland (Cinnamon #14196).
4. **`src/backends/meta-screen-cast-window-stream-src.c`**: record a full
   frame when a shared window changes. Before, it sent only cursor updates,
   so the shared window stayed frozen.
5. **`src/backends/meta-screen-cast-stream-src.c`**: watch the stream's
   PipeWire links on a separate connection. PipeWire 1.6 can keep a producer
   stream in the streaming state after the consumer stops or disconnects.
   Capture now stops until a consumer links again. Fixes high CPU and GPU
   use and lag after a screen share ends.
6. `debian/changelog`: version entries for the local build.

### xdg-desktop-portal-xapp 1.2.4 -> 1.2.4+screencast2

1. **ScreenCast backend** (from PR #31): new files in `src/screencast/`
   (`screencast.c`, `screencastdialog.c`, `muffinscreencast.c` and headers) and
   new D-Bus files `data/org.Cinnamon.xml`,
   `data/org.cinnamon.Muffin.ScreenCast.xml`,
   `data/org.cinnamon.Muffin.DisplayConfig.xml`, `data/xapp-screencast.portal`.
   This backend shows the picker dialog and talks to
   `org.cinnamon.Muffin.ScreenCast`.
2. **Restore tokens** (in `src/screencast/screencast.c`): support
   `persist_mode` and `restore_data` (provider `"XAPP"`, version `1`).
   Chrome sends `persist_mode=1` and the restore token on every
   `SelectSources` call. The backend now remembers the selected monitor or
   window and starts the stream again without showing the picker a second time.
3. `src/meson.build`, `src/xdg-desktop-portal-xapp.c`, `data/meson.build`,
   `debian/control`: register the new backend and files.
4. `debian/changelog`: version entries for the local build.

Full diffs against the original Mint sources are in `patches/`:

- `patches/muffin.patch`
- `patches/xdg-desktop-portal-xapp.patch`

### What is NOT changed

- No changes to `/etc`, your home folder, network, kernel, systemd, PipeWire,
  user groups or login screen.
- No packages are removed. Only 5 existing Mint packages are replaced.
- The revert puts the original 5 packages back. Nothing is left behind after
  `revert.sh`.

---

## 6. Files in this repository

| Path | What it is |
| --- | --- |
| `install.sh` | Install the fix. Rolls back on error. |
| `revert.sh` | Put the stock Mint packages back. |
| `check-screencast.sh` | Check the installed versions and services. |
| `test-muffin-screencast.py` | Direct test of the Muffin ScreenCast service. |
| `debs/` | Prebuilt packages for Linux Mint 27 amd64. |
| `patches/` | Source diffs against the stock Mint sources. |

---

## 7. Rebuild the packages yourself (optional)

You only need this if you want to change the fix. Normal users can use the
debs in `debs/`.

1. Get the matching source code:

   ```bash
   apt source muffin xdg-desktop-portal-xapp
   ```

2. Apply the patch in each source folder:

   ```bash
   cd muffin-6.8.9
   patch -p1 < ../patches/muffin.patch
   cd ../xdg-desktop-portal-xapp-1.2.4
   patch -p1 < ../patches/xdg-desktop-portal-xapp.patch
   ```

3. Install the build tools:

   ```bash
   sudo apt build-dep muffin xdg-desktop-portal-xapp
   sudo apt install build-essential debhelper devscripts meson ninja-build
   ```

4. Build the packages in each source folder:

   ```bash
   DEB_BUILD_OPTIONS="nocheck parallel=$(nproc)" dpkg-buildpackage -b -us -uc -j$(nproc)
   ```

5. Update the file names in `install.sh` (`DEBS=(...)`) and copy the new debs
   into `debs/`. Also bump `debian/changelog` and the version in
   `check-screencast.sh`/README if you change them.

---

## 8. Notes and limits

- Tested on: Linux Mint 27 Cinnamon, Wayland, one laptop display `eDP-1`
  (1920x1080), scale 100% and 125%, Google Meet in Chrome/Brave.
- The fix is for Mint 27 amd64 only. Do not install it on other versions or
  distributions.
- The first share in Chrome can show two pickers: Chrome's own window picker,
  then the Mint portal picker. Only the portal picker is ours. This is normal
  Chrome behavior.
- If a system update upgrades `muffin` or `xdg-desktop-portal-xapp`, apt puts
  the newer stock packages back. The fix is then removed. Run `sudo ./install.sh`
  again only if the stock version is still `6.8.9` / `1.2.4`.
