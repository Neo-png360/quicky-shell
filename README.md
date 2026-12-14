# Quicky — Quickshell bar for MangoWM

A modular, multi-monitor, live-customizable desktop shell for **MangoWM ≥ 0.19** built on
**Quickshell ≥ 0.3** (Qt 6). Includes floating top-bar islands (settings, tags 1–9, system tray,
active window, launcher, Spotify controls, CPU/RAM/GPU monitor, status badges, and power), a
tabbed Start Menu & Control Center, a bottom App Dock, draggable desktop widgets, notifications,
and an optional blurred-wallpaper `greetd` login manager.

## Requirements
- `quickshell` ≥ 0.3.0
- `qt6-svg`, `qt6-declarative`
- `mangowm` with `mmsg` (≥ 0.19)
- `xkeyboard-config` (keyboard layouts), `systemd` (`loginctl` / `systemctl`)
- Audio: `wireplumber` (`wpctl`, PipeWire) **or** `libpulse` (`pactl`, PulseAudio / pipewire-pulse) — auto-detected
- Wi-Fi + ethernet icon: `networkmanager` (`nmcli`) **or** `iwd` (`iwctl`) — auto-detected so `install.sh` never conflicts with an existing network daemon; ethernet always works via sysfs
- Brightness & battery (optional, laptops only): `brightnessctl` and `upower` (UPower daemon, DBus). `install.sh` skips both (and `tlp` / `tlp-pd`) on desktops.
- Clipboard history (optional): `wl-clipboard` (`wl-paste` / `wl-copy`). Stores text and image history strictly in RAM (`tmpfs`, `$XDG_RUNTIME_DIR` / `/dev/shm`), so everything wipes automatically on reboot.
- System tray: built in (DBus `StatusNotifierItem` via `Quickshell.Services.SystemTray`, no extra packages). Appears as a floating island next to workspace tags whenever background apps run a tray icon, and auto-hides when empty.
- Screenshots (optional, installed by `install.sh` from Arch's official `extra` repo — no AUR needed): `grim` (capture), `slurp` (region picker), and `hyprpicker` (screen freeze during region selection, official-repo alternative to `wayfreeze`), plus `wl-clipboard` & `libnotify` for clipboard copy and thumbnail notifications. Optional annotation editor for `quicky screenshot edit`: `satty` or `swappy`.
- Notifications: built in (DBus). Only one notification daemon can run at a time, so either stop `mako` / `dunst` / any other daemon, or turn "Show notifications" off in Settings → Notify.
- App launcher & Bottom Dock: built in (reads your installed `.desktop` apps). Terminal apps automatically use your `terminal` setting in `config.json`, `$TERMINAL`, `xdg-terminal-exec`, or whichever terminal emulator is installed.
- GPU usage (optional, NVIDIA GPUs only): `nvidia-utils` (`nvidia-smi`; skipped by `install.sh` without an NVIDIA GPU). CPU and RAM come from `/proc`, so they need nothing.
  The GPU isn't queried while the driver has it powered down (it shows "off"), so the badge doesn't wake
  the dGPU. Once something else wakes it, raise the refresh interval in Settings → Features or turn the GPU badge off to save battery.
- Bluetooth (optional): `bluez` with `bluetooth.service` running. Quickshell talks to it over DBus (`Quickshell.Bluetooth`), so no CLI tool is needed. The bar button is off by default (toggle in Settings → Features; Start Menu's Bluetooth tab always works).
- Laptop power management (optional, laptops only): `tlp` + `tlp-pd` (`tlpctl`, replaces `power-profiles-daemon`; falls back to `powerprofilesctl` if already installed). `install.sh` auto-detects laptop vs desktop and skips it on desktops (`--laptop` / `--desktop` to override).
- Rebuild Quickshell after Qt updates (`bash install.sh --rebuild`), or it may crash on Qt ABI mismatch.
- Optional: `cava` for the live audio visualizer inside the Spotify popup & desktop widget.
- Optional: `swaybg` for setting theme wallpapers from the Start Menu's Theme tab.
- Optional: `curl` for the Calendar weather forecast and `quicky update`.
- Optional: `greetd` if you choose to enable Quicky Login Manager during `install.sh` (or via `quicky greeter`).
- Optional: `noto-fonts` (default font) and `fontconfig` (`fc-list` for Settings → Size → Font family).

## Install (Arch, CachyOS and other Arch-based systems)

```bash
git clone https://github.com/Neo-png360/quicky-shell.git
cd quicky-shell
bash install.sh
```
`install.sh` walks you through the setup interactively before making changes:
1. scans your hardware (laptop vs desktop, NVIDIA GPU, PipeWire/PulseAudio, active network daemon) and checks dependencies (ignoring packages already installed), showing a clear plan of what will change;
2. asks for your agreement before installing missing packages (`paru` / `yay` / `pacman`, all missing or required-only) and before copying files;
3. installs the bar to `~/.config/quickshell/quicky` (keeping `config.json` & custom `themes/*.json`, backing up any foreign config to `quicky.bak-<date>`), installs the `quicky` CLI on `PATH`, configures MangoWM autostart/keybinds, optionally replaces your default login manager with Quicky Login Manager (`greetd`), and removes the downloaded source folder once done.

Options: `--keep-source` (keep downloaded folder), `--required` (skip optional packages), `--deps-only`, `--check` (report only, change nothing),
`--rebuild` (rebuild quickshell after a Qt update), `--laptop` / `--desktop`, `--greeter` (enable Quicky `greetd` login manager), `-y` / `--yes` (auto-accept prompts), `--no-color`. `INSTALL_DIR=/other/path bash install.sh` installs elsewhere.

## Start / stop
Foreground (errors print in the terminal, **Ctrl+C** closes it):
```bash
quicky
```
Background, logs, update, screenshots, login manager, stop (works from any directory; `qs -c quicky` also works):
```bash
quicky -d
quicky log -f
quicky update
quicky screenshot          # frozen region (also: copy | full | all | window | edit)
quicky greeter             # set up Quicky Login Manager with greetd (--disable to turn off)
quicky greeter-preview     # preview the login screen safely (Esc to close)
quicky uninstall           # completely remove quicky-shell, hooks, greeter & Quicky-installed pkgs
quicky help                # TUI command, IPC & keybind reference
quicky kill
```
Quickshell hot-reloads on save, so a restart is rarely needed. Stop other status bars or notification daemons before launching so they don't compete for top-bar space or DBus notifications. `install.sh` automatically wires `exec_once = quicky` via `~/.config/mango/cfg/quicky-quickshell.conf`.

To run straight from a git checkout while developing: `qs -p /path/to/quicky-shell`.

## MangoWM notes
- **Tags:** at most 9 dots (mango's default `tag_num=9`). Fewer tags: Settings → System.
- **Keyboard layouts:** switching only works for layouts mango knows about. Set
  `xkb_rules_layout = us,ro,ru` in `~/.config/mango/cfg/input.conf` (then reload mango), and keep
  the order of `keyboardLayouts` in `config.json` the same (label ↔ XKB name such as `"English (US)"`).
  The layout menu shows what MangoWM currently reports.
- **Blur:** "Compositor blur" applies frosted glass translucency + Wayland `BackgroundEffect` blur to all shell windows (bar islands, menus, dock, OSD, notifications, frosted widgets).
- **Default keybinds** (installed to `~/.config/mango/cfg/quicky-quickshell.conf`):
  ```
  bindr=SUPER,Super_L,spawn,quicky ipc call bar toggleMenu start
  bind=SUPER,d,spawn,quicky ipc call bar toggleMenu launcher
  bind=SUPER,Escape,spawn,quicky ipc call bar toggleMenu settings
  bind=SUPER,v,spawn,quicky ipc call bar toggleMenu clipboard
  bind=SUPER,p,spawn,quicky ipc call bar togglePower
  bind=SUPER+SHIFT,s,spawn,quicky screenshot
  ```
  Screenshots (`quicky screenshot [region|copy|full|all|window|edit]`): `region` (default) freezes the screen with `hyprpicker`, lets you drag an area with `slurp`, copies the PNG to the clipboard (and Quicky's RAM clipboard history), and saves it to `~/Pictures/Screenshots/`. Press `Esc` or `Super+Shift+S` again to cancel. Override the save folder with `QUICKY_SCREENSHOT_DIR` or disable freezing with `QUICKY_SCREENSHOT_FREEZE=0`.
  Power profiles: `setPowerProfile power-saver|balanced|performance`, `cyclePowerProfile`.
  Widgets: `toggleWidgets`, `toggleWidgetsLock`, `resetWidgets`.
  Menu names: `start settings launcher spotify clipboard layout volume brightness network bluetooth battery monitor calendar power powerOverlay` (plus legacy aliases `cpu`, `ram`, `gpu` → `monitor`).
  Other IPC actions: `toggleBluetooth`, `toggleDnd`, `clearNotifications`, `clearClipboard`, `applyPreset <name>`, `reloadConfig`.
  Media keys with the on-screen meter:
  ```
  bind=NONE,XF86AudioRaiseVolume,spawn,quicky ipc call bar volumeUp
  bind=NONE,XF86AudioLowerVolume,spawn,quicky ipc call bar volumeDown
  bind=NONE,XF86AudioMute,spawn,quicky ipc call bar toggleMute
  bind=NONE,XF86MonBrightnessUp,spawn,quicky ipc call bar brightnessUp
  bind=NONE,XF86MonBrightnessDown,spawn,quicky ipc call bar brightnessDown
  ```

## Backends
Volume, keyboard layout and power run real commands by default; Wi-Fi (`liveNetwork`) defaults to `false` until you toggle Wi-Fi on or enable it in **Settings → System** (or `config.json`). Off means inert local state, never fake data.

| flag | default | runs |
|---|---|---|
| `liveAudio` | `true` | output + input volume/mute via `wpctl` (PipeWire) or `pactl` (PulseAudio); pick in the volume menu (`audioBackend`: auto / pipewire / pulseaudio) |
| `liveNetwork` | `false` | auto-detects active Wi-Fi daemon: `nmcli` (NetworkManager) or `iwctl` (iwd) without conflicting with preinstalled daemons |
| `liveLayout` | `true` | `mmsg dispatch switch_keyboard_layout,<n>` (n from 1) and `mmsg watch keyboardlayout` |
| `livePower` | `true` | `cmdLock`, `cmdSuspend`, `cmdLogout`, `cmdReboot`, `cmdShutdown` (editable strings) |
| — (always) | — | `tlpctl list/set` when `tlp` + `tlp-pd` are installed (or `powerprofilesctl` fallback; hidden on desktops) |
| — (always) | — | Bluetooth via BlueZ DBus (Start Menu Bluetooth tab or optional `bluetooth` bar badge) |

The tags, active window and Spotify are always live: they use `mmsg watch all-monitors` and MPRIS.
If `mmsg` isn't reachable, the tags fall back to a local dummy state.

## Settings
`config.json` is created next to `shell.qml` on first run. Every change in the Settings menu is
saved automatically, and hand edits hot-reload. The Settings menu covers size, theme presets and
hex colors, transparency and blur, animations, icon packs, features, notifications, backends, and Reset to Defaults.

## Notes
- On the very first start `config.json` is created; hand edits hot-reload automatically once the file exists.
- Menus are overlay layer windows: while one is open it holds the keyboard (typing, Escape),
  a click anywhere below the bar closes it, and clicking another bar button switches menus directly.

## Extending
Read `CLAUDE.md` (rules) and `ARCHITECTURE.md` (APIs).
- To add an **island**: create `modules/X.qml`, register it in `services/ModuleRegistry.qml`, and add its id to `layoutLeft`, `layoutCenter` or `layoutRight`.
- To add a **status badge**: create `modules/status/X.qml`, register it in `statusBadges`, and add it to `statusItems`.
- To add a **desktop widget**: create `widgets/XWidget.qml` and register it in `services/WidgetRegistry.qml`.
- To add a **setting**: add its default in `services/ConfigDefaults.js` and a typed property in `ConfigService`'s JsonAdapter.
- To add an **icon pack**: copy `assets/icons/default/` and add the folder name to `Theme.iconPacks`.
