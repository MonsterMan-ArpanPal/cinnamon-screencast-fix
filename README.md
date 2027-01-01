# Cinnamon Screen Sharing Fix for Linux Mint 27 (Wayland)

This is a **temporary fix** for Linux Mint 27 Cinnamon Wayland at 100% display
scale, until Mint 28 adds screen sharing. You can share your whole screen or
one window in Google Meet, Chrome, Brave, Discord and other apps that use the
ScreenCast portal.

It installs two small rebuilds of Mint packages:

- **Muffin** (the window manager) with the Muffin ScreenCast service turned on.
- **xdg-desktop-portal-xapp** (the portal backend) with a ScreenCast backend
  that uses the Muffin ScreenCast service.

The fix is temporary. It does not hold or pin any package. A normal Mint update
that ships a newer `muffin` or `xdg-desktop-portal-xapp` puts the stock packages
back automatically. You can also remove the fix at any time with one command.
Nothing else on your computer is changed: no config files, no network settings,
no kernel changes, no extra services and no new apt repositories.

---

## 1. Install

**Requirements**

- Linux Mint 27 Cinnamon, **Wayland** session
- 64-bit (amd64) computer
- Internet access, so `apt` can solve dependencies

**One command install**

Copy and paste this command in a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/install.sh | sudo bash
```

The script downloads this repository, installs the 5 packages and shows the
result. Then **log out and log back in**. Muffin only loads the fix after a
new login. After that, run the check command in section 2.

**Install from a clone (optional)**

1. Clone this repository or download the ZIP, then open a terminal in the
   folder.
2. Run the install script:

   ```bash
   sudo ./install.sh
   ```

3. **Log out and log back in.**
4. Run the check script (see below).

**What the script does**

- It checks that you are on Linux Mint 27, amd64.
- It installs the 5 packages in `debs/` with `apt` and removes the old state
  folder from earlier versions, so the fix leaves no extra files.
- It checks that the right versions are installed.
- **If the install fails or the version check fails, it puts the stock Mint
  packages back automatically.** Then your system is unchanged.

---

## 2. Check

After you log out and log in again, copy and paste this command in a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/check-screencast.sh | bash
```

If you cloned the repository, you can also run it from the folder:

```bash
./check-screencast.sh
```

The script prints `PASS` or `FAIL` for each item:

| Check | Good result |
| --- | --- |
| System | Linux Mint 27, amd64, Wayland, Cinnamon |
| `muffin` | `6.8.9+mint27+screencast8` |
| `muffin-common` | `6.8.9+mint27+screencast8` |
| `libmuffin0` | `6.8.9+mint27+screencast8` |
| `gir1.2-meta-muffin-0.0` | `6.8.9+mint27+screencast8` |
| `xdg-desktop-portal-xapp` | `1.2.4+mint27+screencast6` |
| Portal backend file | `xapp-screencast.portal` is installed |
| Services | PipeWire, `xdg-desktop-portal` and `xdg-desktop-portal-xapp` are active |
| Muffin ScreenCast service | a version number, for example `3` |
| Portal ScreenCast interface | a version number, for example `3` |
| Direct stream test | PipeWire node is in the graph as a video stream |

The last line of the output is `PASS` or `FAIL`. The script exits with code 0
on success and 1 on failure.

If the Muffin ScreenCast line fails, log out and log in again. The old Muffin
is still in memory until you log in again.

The check script runs a direct test of the Muffin ScreenCast service with no
dialog. To skip that test from a clone, run:

```bash
./check-screencast.sh --no-stream
```

To skip it with the copy-paste command:

```bash
curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/check-screencast.sh | bash -s -- --no-stream
```

You can also run the direct test by itself from a clone:

```bash
python3 test-muffin-screencast.py
```

It picks a connected display connector automatically. To test a different
connector, pass it as an argument, for example
`python3 test-muffin-screencast.py DP-1`.

**Real test**

1. Open Google Meet in Chrome or Brave and start a meeting.
2. Click **Present** / **Share**.
3. Pick **Entire screen** or **Window** in the portal dialog.
4. Click **Share**.

Good result: the portal picker shows **once** after Meet's Share button, and
the video is smooth. The picker updates in place when you switch between
Entire screen and Window.

Note: Chrome can show its own picker first on the first share. That is normal
Chrome behavior and not part of this fix.

---

## 3. Revert to the stock system (undo the fix)

Copy and paste this command in a terminal at any time:

```bash
curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/revert.sh | sudo bash
```

If you cloned the repository, you can also run `sudo ./revert.sh` from the
folder.

Then log out and log back in.

The script puts the stock Linux Mint 27 packages back:

- `muffin=6.8.9+mint27`
- `muffin-common=6.8.9+mint27`
- `libmuffin0=6.8.9+mint27`
- `gir1.2-meta-muffin-0.0=6.8.9+mint27`
- `xdg-desktop-portal-xapp=1.2.4+mint27`

It finds the current stock versions from the apt repositories. It works even
after Mint publishes newer stock packages. It also removes the old state
folder `/var/lib/cinnamon-screencast-fix` from earlier versions.

Check the result with `./check-screencast.sh --no-stream`. The versions will be
`6.8.9+mint27` and `1.2.4+mint27` again, and the check script will fail,
because the fix is removed.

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
4. Open a terminal and run:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/revert.sh | sudo bash
   ```

5. Log out. Pick **Cinnamon (Wayland)** again.

On X11, screen sharing does not use this portal path, so the stock packages
are the right choice there.

**If X11 does not work either:**

1. Press `Ctrl+Alt+F3` to switch to a text console (TTY).
2. Log in with your user name and password.
3. Run:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/MonsterMan-ArpanPal/cinnamon-screencast-fix/main/revert.sh | sudo bash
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

Only two packages are changed. Their version numbers include `mint27+screencastN`,
so it is easy to see what is installed. These versions sort above the current
stock versions (`6.8.9+mint27` and `1.2.4+mint27`) but below later Mint
versions, like `+mint28`. So a normal Mint update replaces the fix with the
stock packages.

### Muffin 6.8.9 -> 6.8.9+mint27+screencast8

This build is for 100% display scale only. Fractional scaling changes are not
included.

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
   so the shared window stayed frozen. Window streams also use the display
   refresh rate instead of a fixed 60 fps.
5. **`src/backends/meta-screen-cast-stream-src.c`**: watch the stream's
   PipeWire links on a separate connection. PipeWire 1.6 can keep a producer
   stream in the streaming state after the consumer stops or disconnects.
   Capture now stops until a consumer links again. Fixes high CPU and GPU
   use and lag after a screen share ends. Use 4 PipeWire buffers instead of
   16 (less memory to allocate at start), and retry the first frame when no
   buffer is ready yet instead of waiting for window damage.
6. `debian/changelog`: version entries for the local build.

### xdg-desktop-portal-xapp 1.2.4 -> 1.2.4+mint27+screencast6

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
3. **One picker window** (in `src/screencast/screencast.c` and
   `screencastdialog.c`): Chrome starts a new portal request when you switch
   between Entire screen and Window in its preview picker. The backend now
   reuses the same window and updates its contents in place instead of opening
   a new window. A cancelled request keeps the window for a short time so the
   next request can take it over.
4. **Faster picker**: the window shows immediately. It no longer waits for
   the first 4 preview images. Previews are cached while you switch between
   Entire screen and Window. The extra 100 ms wait after clicking Share was
   removed.
5. **Cleanup**: removed the old dialog destroy code and merged the repeated
   monitor and window item creation code into helpers.
6. **Faster start**: preview image work stops at once when you click Share,
   so it does not slow down the start of the stream.
7. `src/meson.build`, `src/xdg-desktop-portal-xapp.c`, `data/meson.build`,
   `debian/control`: register the new backend and files.
8. `debian/changelog`: version entries for the local build.

Full diffs against the original Mint sources are in `patches/`:

- `patches/muffin.patch`
- `patches/xdg-desktop-portal-xapp.patch`

### What is NOT changed

- No changes to `/etc`, your home folder, network, kernel, systemd, PipeWire,
  user groups or login screen.
- No packages are removed. Only 5 existing Mint packages are replaced.
- No package is held or pinned, so the fix does not block Mint updates.
- A newer Mint package replaces the fix automatically. After that, log out and
  log in again to load the stock Muffin. No extra files are left behind.
- The revert puts the stock packages back at any time. `revert.sh` also removes
  the old state folder from earlier versions.

---

## 6. Files in this repository

| Path | What it is |
| --- | --- |
| `install.sh` | Install the fix. Rolls back on error. |
| `revert.sh` | Put the stock Mint packages back. |
| `check-screencast.sh` | Check the installed packages, services and stream. |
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

   The portal patch adds new files. Use `git apply` if `patch` warns about
   new files:

   ```bash
   git apply ../patches/xdg-desktop-portal-xapp.patch
   ```

3. Install the build tools:

   ```bash
   sudo apt build-dep muffin xdg-desktop-portal-xapp
   sudo apt install build-essential debhelper devscripts meson ninja-build
   ```

4. Build the packages in each source folder:

   ```bash
   # Muffin
   DEB_BUILD_OPTIONS="nocheck parallel=$(nproc)" dpkg-buildpackage -b -us -uc -j$(nproc)

   # Portal
   DEB_BUILD_OPTIONS="nocheck" dpkg-buildpackage -b -us -uc -j$(nproc)
   ```

5. Copy the new debs into `debs/`, remove the old debs, and update the file
   names in `install.sh` (`DEBS=(...)`). Also update the version in
   `check-screencast.sh`, `README.md` and `debian/changelog` if you change it.

---

## 8. Notes and limits

- Tested on: Linux Mint 27 Cinnamon, Wayland, one laptop display `eDP-1`
  (1920x1080), 100% display scale, Google Meet in Chrome/Brave.
- This fix is for 100% display scale. It does not change fractional scaling.
- The fix is for Mint 27 amd64 only. Do not install it on other versions or
  distributions.
- The first share in Chrome can show two pickers: Chrome's own window picker,
  then the Mint portal picker. Only the portal picker is ours. This is normal
  Chrome behavior.
- This fix is temporary, until Mint 28 includes screen sharing. A Mint update
  with a newer `muffin` or `xdg-desktop-portal-xapp` replaces the fix with the
  stock packages. Log out and log in again after such an update.
- Do not hold or pin these 5 packages. That would block Mint updates.
- If you want stock Mint now, run the revert command in section 3.
