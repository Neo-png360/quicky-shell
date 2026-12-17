# #quicky — Quickshell bar for MangoWM (`tablet-laptop-experimental`)

> **Branch note:** `tablet-laptop-experimental` includes everything from `experimental` plus
> 2-in-1 / tablet-laptop features: automatic touchscreen detection & MangoWM sync, accelerometer
> auto-rotate, a built-in virtual on-screen keyboard, Start Menu screen brightness & keyboard
> backlight sliders, a **Power Profile** bar island (Power Efficient / Balanced / Performance),
> **AMD iGPU/dGPU** GPU monitoring, and a **Global UI scale** setting.

A modular, multi-monitor, live-customizable desktop shell (**`#quicky`**) for **MangoWM ≥ 0.19**
built on **Quickshell ≥ 0.3** (Qt 6). Includes floating or connected top-bar islands (settings,
tags 1–9, system tray, active window, launcher, rotating-vinyl Spotify controls, CPU/RAM/GPU
monitor, status badges, power profile picker, and notification history), a top-dropping Start Menu
& Control Center, a bottom App Dock, draggable desktop widgets, a built-in virtual keyboard,
notifications, cursor themes & Windows-style middle-click scrolling, global UI scaling,
English/Romanian date localization, and an optional blurred-wallpaper `greetd` login manager with
auto-login support.

## Requirements
- `quickshell` ≥ 0.3.0
- `qt6-svg`, `qt6-declarative`
- `mangowm` with `mmsg` (≥ 0.19)
- `xkeyboard-config` (keyboard layouts), `systemd` (`loginctl` / `systemctl`)
- USB auto-mount: `udisks2` (`udisksctl`, required — automatically mounts plugged USB drives and shows a required USB icon next to the clock that opens your file manager on click)
- Screen-sharing portals: `xdg-desktop-portal` + `xdg-desktop-portal-wlr` (installed by `install.sh` for Discord / browser / OBS screensharing on MangoWM, and intentionally kept on the system on uninstall)
- Audio & per-app stream controls: `wireplumber` (`wpctl`), `pipewire-audio` (`libspa-bluez5.so` for Bluetooth headphones/speakers), and `pipewire-pulse` (`pactl` for per-application Volume & Microphone controls) — **or** `libpulse` + `pulseaudio-bluetooth` on native PulseAudio — auto-detected
- Wi-Fi + ethernet icon: `networkmanager` (`nmcli`), `iwd` (`iwctl`), **or** `wpa_supplicant` (`wpa_cli`) — `install.sh` auto-detects your active Wi-Fi/network stack and configures `#quicky` to work alongside it (pairing `systemd-networkd` / `dhcpcd` setups with `iwd` when no Wi-Fi daemon is active); ethernet always works via sysfs
- Brightness, keyboard backlight & battery (optional, laptops only): `brightnessctl` (screen + `*::kbd_backlight` LEDs) and `upower` (UPower daemon, DBus). `install.sh` skips both (and `power-profiles-daemon`) on desktops.
- 2-in-1 tablet-laptop & touchscreen (optional, laptops only): `iio-sensor-proxy` (`monitor-sensor`) + `wlr-randr` for screen auto-rotation, and `wtype` (or `ydotool` fallback) so the built-in virtual on-screen keyboard can type into Wayland apps. Touchscreen detection runs rootlessly via sysfs / `mmsg get all-devices` and syncs `touch_enable=1`, `touch_enable_mouse_emulation=1`, internal display pinning, and `tablet_on`/`tablet_off` switchbinds to `~/.config/mango/cfg/quicky-tablet.conf` automatically when a touchscreen or convertible chassis is detected.
- Clipboard history (optional): `wl-clipboard` (`wl-paste` / `wl-copy`). Stores text and image history strictly in RAM (`tmpfs`, `$XDG_RUNTIME_DIR` / `/dev/shm`), so everything wipes automatically on reboot.
- System tray: built in (DBus `StatusNotifierItem` via `Quickshell.Services.SystemTray`, no extra packages). Appears as a floating island next to workspace tags whenever background apps run a tray icon, and auto-hides when empty.
- Screenshots (optional, installed by `install.sh` from Arch's official `extra` repo — no AUR needed): `grim` (capture), `slurp` (region picker), and `hyprpicker` (screen freeze during region selection, official-repo alternative to `wayfreeze`), plus `wl-clipboard` & `libnotify` for clipboard copy and thumbnail notifications. Optional annotation editor for `quicky screenshot edit`: `satty` or `swappy`.
- Notifications & Notification History island: built in (DBus). Only one notification daemon can run at a time, so either stop `mako` / `dunst` / any other daemon, or turn "Show notifications" off in Settings → Notify.
- App launcher & Bottom Dock: built in (reads your installed `.desktop` apps). Terminal apps automatically use your `terminal` setting in `config.json`, `$TERMINAL`, `xdg-terminal-exec`, or whichever terminal emulator is installed.
- GPU usage: **AMD iGPU/dGPU** works out of the box via `amdgpu` sysfs (no extra packages; falls back to the active AMD iGPU on hybrid laptops while an NVIDIA dGPU sleeps). **NVIDIA** GPUs use `nvidia-utils` (`nvidia-smi`; skipped by `install.sh` without an NVIDIA GPU). CPU and RAM come from `/proc`, so they need nothing.
  The GPU isn't queried while the driver has it powered down (it shows "off"), so the badge doesn't wake
  the dGPU. Once something else wakes it, raise the refresh interval in Settings → Features or turn the GPU badge off to save battery.
- Bluetooth (optional): `bluez` + `bluez-utils` (`bluetoothctl`) with `bluetooth.service` running, plus `pipewire-audio` (`libspa-bluez5.so`) for A2DP/HFP Bluetooth audio outputs. `#quicky` stops HCI discovery before pairing/connecting and registers a BlueZ authorization agent so headphones pair, stay connected, and appear immediately as audio outputs.
- Laptop power profiles (optional, laptops only): `power-profiles-daemon` (`powerprofilesctl`). `install.sh` never installs TLP and never removes power-profiles-daemon: switching to TLP caused hard reboots on an NVIDIA hybrid laptop. If you installed TLP yourself, the bar uses `tlpctl` instead and the installer leaves it alone. `install.sh` auto-detects laptop vs desktop and skips it on desktops (`--laptop` / `--desktop` to override).
- Rebuild Quickshell after Qt updates (`bash install.sh --rebuild`), or it may crash on Qt ABI mismatch.
- Optional: `cava` for the live audio visualizer inside the Spotify popup & desktop widget.
- Optional: `swaybg` for setting theme wallpapers from the Start Menu's Theme tab.
- Optional: `curl` for the Calendar weather forecast and `quicky update`.
- Optional: `greetd` if you choose to enable `#quicky` Login Manager during `install.sh` (or via `quicky greeter`), with optional auto-login & default user controls in Start Menu → Login.
- Optional: `noto-fonts` (default font) and `fontconfig` (`fc-list` for Settings → Size → Font family).

## Install (Arch, CachyOS and other Arch-based systems — `tablet-laptop-experimental` branch)

```bash
git clone -b tablet-laptop-experimental https://github.com/Neo-png360/quicky-shell.git
cd quicky-shell
bash install.sh
```

Already have `#quicky` installed from `main` or `experimental`? Switch directly to `tablet-laptop-experimental` without re-cloning:
```bash
QUICKY_BRANCH=tablet-laptop-experimental quicky update
```

`install.sh` walks you through the setup interactively before making changes:
1. scans your hardware (laptop vs desktop, NVIDIA GPU, PipeWire/PulseAudio, active Wi-Fi/network daemon) and checks dependencies (ignoring packages already installed), showing a clear plan of what will change;
2. asks for your agreement before installing missing packages (`paru` / `yay` / `pacman`, all missing or required-only) and before copying files;
3. installs `#quicky` to `~/.config/quickshell/quicky` (storing all user settings & custom themes in 1 file at `~/.config/quicky/config.json`, migrating any legacy config, and backing up any foreign config to `quicky.bak-<date>`), installs the `quicky` CLI on `PATH` (pinned to `tablet-laptop-experimental` for future `quicky update` runs), configures MangoWM autostart/keybinds + `xdg-desktop-portal-wlr` screensharing, optionally sets up `#quicky` Login Manager (`greetd`), and removes the downloaded source folder once done.

Options: `--keep-source` (keep downloaded folder), `--required` (skip optional packages), `--deps-only`, `--check` (report only, change nothing),
`--rebuild` (rebuild quickshell after a Qt update), `--laptop` / `--desktop`, `--greeter` (enable `#quicky` `greetd` login manager), `-y` / `--yes` (auto-accept prompts), `--no-color`. `INSTALL_DIR=/other/path bash install.sh` installs elsewhere.

## Start / stop
Foreground (errors print in the terminal, **Ctrl+C** closes it):
```bash
quicky
```
Background, logs, update, screenshots, login manager, stop (works from any directory; `qs -c quicky` also works):
```bash
quicky -d
quicky log -f
quicky config              # print path to your 1 shareable config file (~/.config/quicky/config.json)
quicky export [file]       # export a clean shareable config (incl. custom themes; --include-private for backup)
quicky import <file>       # import a shared config file & live-reload #quicky (--overwrite-private optional)
quicky update
quicky screenshot          # frozen region (also: copy | full | all | window | edit)
quicky greeter             # set up #quicky Login Manager with greetd (--disable to turn off)
quicky greeter-preview     # preview the login screen safely (Esc to close)
quicky uninstall           # completely remove #quicky, hooks, greeter & quicky-installed pkgs (keeps portals)
quicky help                # TUI command, IPC & keybind reference
quicky kill
```
Quickshell hot-reloads on save, so a restart is rarely needed. Stop other status bars or notification daemons before launching so they don't compete for top-bar space or DBus notifications. `install.sh` automatically wires `exec_once = quicky` via `~/.config/mango/cfg/quicky-quickshell.conf`.

To run straight from a git checkout while developing: `qs -p /path/to/quicky-shell`.

## MangoWM notes
- **Tags & `Super+Tab`:** at most 9 dots (mango's default `tag_num=9`). Fewer tags or toggling `Super+Tab` workspace scrolling: Settings → System → Bar.
- **Keyboard layouts:** switching only works for layouts mango knows about. Set
  `xkb_rules_layout = us,ro,ru` in `~/.config/mango/cfg/input.conf` (then reload mango), and keep
  the order of `keyboardLayouts` in `config.json` the same (label ↔ XKB name such as `"English (US)"`).
  The layout menu shows what MangoWM currently reports.
- **Blur & opacity:** "Compositor blur" applies frosted glass translucency + Wayland `BackgroundEffect` blur to all shell windows (bar islands, menus, dock, OSD, notifications, frosted widgets).
- **Cursor themes & Windows middle-click scroll:** Pick any installed XCursor theme, cursor size, and Windows-style middle-click scroll (disables middle-click primary-selection paste and enables on-button-down scrolling in MangoWM) in **Start Menu → Theme → Cursor**.
- **2-in-1 / touchscreen & virtual keyboard:** When a touchscreen or convertible chassis is detected, `#quicky` syncs `touch_enable=1`, `touch_enable_mouse_emulation=1`, internal display pinning, and `tablet_on`/`tablet_off` switchbinds to `~/.config/mango/cfg/quicky-tablet.conf` (configurable under **Settings → System → Tablet & Touch**). The built-in virtual keyboard opens automatically when tapping shell text fields with touch/stylus; for external apps, use the Start Menu **Keyboard** tile or bind a key/gesture to `quicky ipc call bar toggleKeyboard`.
- **Global UI scale & Power Profile island:** Scale the entire shell proportionally under **Settings → Size → Global scale** (`60%`–`180%`, or `quicky ipc call bar setScale <0.5..2.0>`). The **Power Profile** bar island (`powerProfile`, toggleable in **Settings → Features**) lets you switch between **Power Efficient**, **Balanced**, and **Performance** (right-click or scroll to cycle) and auto-hides when no profile daemon is installed.
- **Default keybinds** (installed to `~/.config/mango/cfg/quicky-quickshell.conf` + `quicky-theme.conf`):
  ```
  bindr=SUPER,Super_L,spawn,quicky ipc call bar toggleMenu start
  bind=SUPER,Tab,spawn,quicky ipc call bar nextWorkspace
  bind=SUPER+SHIFT,Tab,spawn,quicky ipc call bar prevWorkspace
  bind=SUPER,d,spawn,quicky ipc call bar toggleMenu launcher
  bind=SUPER,Escape,spawn,quicky ipc call bar toggleMenu settings
  bind=SUPER,v,spawn,quicky ipc call bar toggleMenu clipboard
  bind=SUPER,h,spawn,quicky ipc call bar toggleMenu notifications
  bind=SUPER,p,spawn,quicky ipc call bar togglePower
  bind=SUPER+SHIFT,s,spawn,quicky screenshot
  ```
  Screenshots (`quicky screenshot [region|copy|full|all|window|edit]`): `region` (default) freezes the screen with `hyprpicker`, lets you drag an area with `slurp`, copies the PNG to the clipboard (and `#quicky`'s RAM clipboard history), and saves it to `~/Pictures/Screenshots/`. Press `Esc` or `Super+Shift+S` again to cancel. Override the save folder with `QUICKY_SCREENSHOT_DIR` or disable freezing with `QUICKY_SCREENSHOT_FREEZE=0`.
  Workspaces: `nextWorkspace`, `prevWorkspace`.
  Power profiles: `setPowerProfile power-saver|balanced|performance`, `cyclePowerProfile`.
  Widgets: `toggleWidgets`, `toggleWidgetsLock`, `resetWidgets`.
  Menu names: `start settings launcher spotify clipboard layout volume brightness network bluetooth battery monitor calendar powerProfile notifications powerOverlay` (plus legacy aliases `cpu`, `ram`, `gpu` → `monitor`).
  Tablet / 2-in-1: `toggleAutoRotate`, `setOrientation <normal|90|180|270>`, `toggleKeyboard`, `showKeyboard`, `hideKeyboard`, `setTabletMode <on|off|toggle>`.
  Other IPC actions: `toggleBluetooth`, `clearNotifications`, `clearClipboard`, `applyPreset <name>`, `setScale <0.5..2.0>`, `resetSettings`.
  Media keys with the on-screen meter:
  ```
  bind=NONE,XF86AudioRaiseVolume,spawn,quicky ipc call bar volumeUp
  bind=NONE,XF86AudioLowerVolume,spawn,quicky ipc call bar volumeDown
  bind=NONE,XF86AudioMute,spawn,quicky ipc call bar toggleMute
  bind=NONE,XF86MonBrightnessUp,spawn,quicky ipc call bar brightnessUp
  bind=NONE,XF86MonBrightnessDown,spawn,quicky ipc call bar brightnessDown
  bind=NONE,XF86KbdBrightnessUp,spawn,quicky ipc call bar kbdBacklightUp
  bind=NONE,XF86KbdBrightnessDown,spawn,quicky ipc call bar kbdBacklightDown
  ```

## Backends
Volume, Wi-Fi, keyboard layout, and power run real commands by default (`liveAudio`, `liveNetwork`, `liveLayout`, `livePower` all default to `true`, toggleable in **Settings → System** or `config.json`). Off means inert local state, never fake data.

| flag | default | runs |
|---|---|---|
| `liveAudio` | `true` | output + input volume/mute + per-app streams via `wpctl` (PipeWire) and/or `pactl` (PulseAudio / pipewire-pulse); pick in the volume menu (`audioBackend`: auto / pipewire / pulseaudio) |
| `liveNetwork` | `true` | auto-detects active Wi-Fi daemon: `nmcli` (NetworkManager), `iwctl` (iwd), or `wpa_cli` (wpa_supplicant) without conflicting with preinstalled daemons |
| `liveLayout` | `true` | `mmsg dispatch switch_keyboard_layout,<n>` (n from 1) and `mmsg watch keyboardlayout` |
| `livePower` | `true` | `cmdLock`, `cmdSuspend`, `cmdLogout`, `cmdReboot`, `cmdShutdown` (editable strings) |
| — (always) | — | `powerprofilesctl list/set` (or `tlpctl` if you installed TLP yourself; hidden on desktops) |
| — (always) | — | Bluetooth via BlueZ DBus + `scripts/bt-helper.sh` agent (Start Menu Bluetooth tab or optional `bluetooth` bar badge) |

The tags, active window and Spotify are always live: they use `mmsg watch all-monitors` and MPRIS.
If `mmsg` isn't reachable, the tags fall back to a local dummy state.

## Settings & Sharing
All user settings **and** custom saved themes are stored together in **1 single file**:
`~/.config/quicky/config.json` (overridable via `QUICKY_CONFIG`, auto-migrated from legacy installs).
Every change in the Settings menu is saved automatically, and dropping or editing that file hot-reloads `#quicky` live.
To share your setup with someone else, either share `~/.config/quicky/config.json` directly, click **Export file** under **Settings → System → Config & Sharing**, or run `quicky export` / `quicky import <file>`.

## Notes
- On the very first start `config.json` is created; hand edits hot-reload automatically once the file exists.
- Menus are overlay layer windows: while one is open it holds the keyboard (typing, Escape),
  clicking anywhere outside the open menu — on the same monitor or any other connected monitor — closes it, and clicking another bar button switches menus directly.

## Extending
Read `CLAUDE.md` (rules) and `ARCHITECTURE.md` (APIs).
- To add an **island**: create `modules/X.qml`, register it in `services/ModuleRegistry.qml`, and add its id to `layoutLeft`, `layoutCenter` or `layoutRight`.
- To add a **status badge**: create `modules/status/X.qml`, register it in `statusBadges`, and add it to `statusItems`.
- To add a **desktop widget**: create `widgets/XWidget.qml` and register it in `services/WidgetRegistry.qml`.
- To add a **setting**: add its default in `services/ConfigDefaults.js` and a typed property in `ConfigService`'s JsonAdapter.
- To add an **icon pack**: copy `assets/icons/default/` and add the folder name to `Theme.iconPacks`.
