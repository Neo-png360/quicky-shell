# Floating Islands — Quickshell bar for MangoWM

hashtag_quickieshell

This is a ai slop shell 🤯

A modular, multi-monitor, live-customizable top bar for **MangoWM ≥ 0.19** built on
**Quickshell ≥ 0.3** (Qt 6). Floating islands: settings, tags 1–9, active window, Spotify
controls, layout / volume + mic / Wi-Fi / clock, and power. Every button opens its own
pull-down menu.

> **Status: loads and runs** (first launches done by the user). Later changes are made
> without running Quickshell here; check `qs log -f` after updating.

## Requirements
- `quickshell` ≥ 0.3.0
- `qt6-svg` (installed), `qt6-declarative` (installed)
- `mangowm` with `mmsg` (installed, 0.19.9)
- Audio: `wireplumber` (`wpctl`, PipeWire) **or** `libpulse` (`pactl`, PulseAudio / pipewire-pulse) — auto-detected
- Wi-Fi + ethernet icon: `networkmanager` (`nmcli`) **or** `iwd` (`iwctl`) — auto-detected so `install.sh` never conflicts with an existing network daemon; ethernet always works via sysfs
- Brightness & battery (optional, laptops only): `brightnessctl` and `upower` (UPower daemon, DBus). `install.sh` skips both (and `power-profiles-daemon`) on desktops.
- Clipboard history (optional): `wl-clipboard` (`wl-paste` / `wl-copy`). Stores text and image history strictly in RAM (`tmpfs`, `$XDG_RUNTIME_DIR`), so everything wipes automatically on reboot.
- System tray: built in (DBus `StatusNotifierItem` via `Quickshell.Services.SystemTray`, no extra packages). Appears as a floating island next to workspace tags whenever background apps run a tray icon, and auto-hides when empty.
- Screenshots (optional, installed by `install.sh` from Arch's official `extra` repo — no AUR needed): `grim` (capture), `slurp` (region picker), and `hyprpicker` (screen freeze during region selection, official-repo alternative to `wayfreeze`), plus `wl-clipboard` & `libnotify` for clipboard copy and thumbnail notifications. Optional annotation editor for `quicky screenshot edit`: `satty` or `swappy` (also in Arch `extra`).
- Notifications: built in (DBus). Only one notification daemon can run at a time, so either stop
  noctalia / mako / dunst, or turn "Show notifications" off in Settings → Features.
- App launcher: built in (reads your installed `.desktop` apps). Terminal apps automatically use your
  `terminal` setting in `config.json`, `$TERMINAL`, `xdg-terminal-exec`, or whichever terminal emulator is installed.
- GPU usage (optional, NVIDIA GPUs only): `nvidia-utils` (`nvidia-smi`; skipped by `install.sh` without an NVIDIA GPU). CPU and RAM come from `/proc`, so they need nothing.
  The GPU isn't queried while the driver has it powered down (it shows "off"), so the badge doesn't wake
  the dGPU. Once something else wakes it, polling every few seconds can keep it awake; raise the refresh
  interval in Settings → Features, or turn the GPU badge off, to save battery.
- Bluetooth (optional): `bluez` with `bluetooth.service` running. Quickshell talks to it over DBus
  (its `Quickshell.Bluetooth` module), so no CLI tool is needed. Turn the badge on or off in Settings → Features.
- Laptop power profiles (optional, laptops only): `power-profiles-daemon` (`powerprofilesctl`, service enabled). `install.sh` auto-detects laptop vs desktop and skips it on desktops (`--laptop` / `--desktop` to override).
  Without it the "Power profile" section in the power menu simply stays hidden.
- Rebuild Quickshell after Qt updates (`bash install.sh --rebuild`), or it may crash
- Optional: `cava` for the live audio visualizer inside the Spotify popup.
- Optional: `swaybg` for setting theme wallpapers from the Start Menu's Theme tab.
- Optional: `greetd` if you choose to enable Quicky Login Manager during `install.sh` (or via `quicky greeter`).
- Optional: a bold geometric font (set it in Settings → Size → Font family). The list comes from
  `fc-list` (`fontconfig`) and shows only scalable fonts with Latin letters; a font with broken sizes
  falls back to Noto Sans.

## Install (Arch, CachyOS and other Arch-based systems)
No GitHub account or `git` required:
```bash
tmp=$(mktemp -d) && curl -fsSL https://github.com/Neo-png360/quicky-shell/archive/refs/heads/experimental.tar.gz | tar -xz --strip-components=1 -C "$tmp" && bash "$tmp/install.sh"
```
Or via `git`:
```bash
git clone -b experimental https://github.com/Neo-png360/quicky-shell.git
cd quicky-shell
bash install.sh
```
`install.sh` walks you through the setup interactively before making changes:
1. scans your hardware (laptop vs desktop, NVIDIA GPU, PipeWire/PulseAudio) and checks dependencies (ignoring packages already installed), showing a clear plan of what will change;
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
Quickshell hot-reloads on save, so a restart is rarely needed. To see the bar alone, stop
Noctalia first with `pkill noctalia`, and bring it back later with `noctalia &`.
To start it with MangoWM, in `~/.config/mango/cfg/autostart.conf` replace `exec_once = noctalia &` with
`exec_once = quicky` (running both gives you two bars).

To run straight from a git checkout while developing: `qs -p /path/to/quicky-shell`.

## MangoWM notes
- **Tags:** at most 9 dots (mango's default `tag_num=9`). Fewer tags: Settings → System.
- **Keyboard layouts:** switching only works for layouts mango knows about. Set
  `xkb_rules_layout = us,ro,ru` in `~/.config/mango/cfg/input.conf` (then reload mango), and keep
  the order of `keyboardLayouts` in `config.json` the same (label ↔ XKB name such as `"English (US)"`).
  The layout menu shows what MangoWM currently reports.
- **Blur:** "Compositor blur" applies frosted glass translucency + Wayland `BackgroundEffect` blur to all shell windows (bar islands, menus, OSD, notifications).
- **Keybinds** (via `quicky` / `quicky ipc`):
  ```
  bind=SUPER,Escape,spawn,quicky ipc call bar toggleMenu settings
  bind=SUPER,space,spawn,quicky ipc call bar toggleMenu launcher
  bind=SUPER,v,spawn,quicky ipc call bar toggleMenu clipboard
  bind=SUPER,p,spawn,quicky ipc call bar togglePower
  bind=SUPER+SHIFT,s,spawn,quicky screenshot
  bind=SUPER,F5,spawn,quicky ipc call bar cyclePowerProfile
  ```
  Screenshots (`quicky screenshot [region|copy|full|all|window|edit]`): `region` (default) freezes the screen with `hyprpicker`, lets you drag an area with `slurp`, copies the PNG to the clipboard (and Quicky's RAM clipboard history), and saves it to `~/Pictures/Screenshots/`. Press `Esc` or `Super+Shift+S` again to cancel. Override the save folder with `QUICKY_SCREENSHOT_DIR` or disable freezing with `QUICKY_SCREENSHOT_FREEZE=0`.
  Power profiles: `setPowerProfile power-saver|balanced|performance`, `cyclePowerProfile`.
  Menu names: `settings launcher spotify clipboard layout volume brightness network bluetooth battery cpu ram gpu calendar power powerOverlay`.
  Bluetooth power: `toggleBluetooth`. Notifications: `clearNotifications`. Clipboard: `clearClipboard`.
  Media keys with the on-screen meter (replace the noctalia lines in keybinds.conf if you like):
  ```
  bind=NONE,XF86AudioRaiseVolume,spawn,quicky ipc call bar volumeUp
  bind=NONE,XF86AudioLowerVolume,spawn,quicky ipc call bar volumeDown
  bind=NONE,XF86AudioMute,spawn,quicky ipc call bar toggleMute
  bind=NONE,XF86MonBrightnessUp,spawn,quicky ipc call bar brightnessUp
  bind=NONE,XF86MonBrightnessDown,spawn,quicky ipc call bar brightnessDown
  ```
  Menus opened from a keybind may close at once, because the compositor can refuse the
  input grab when it doesn't come from a click.

## Backends (on by default)
Volume, Wi-Fi, keyboard layout and power run real commands. Turn any of them off in
**Settings → System** (or `config.json`); off means inert local state, never fake data.

| flag | runs |
|---|---|
| `liveAudio` | output + input volume/mute via `wpctl` (PipeWire) or `pactl` (PulseAudio); pick in the volume menu (`audioBackend`: auto / pipewire / pulseaudio) |
| `liveNetwork` | auto-detects active Wi-Fi daemon: `nmcli` (NetworkManager) or `iwctl` (iwd) without conflicting with preinstalled daemons |
| `liveLayout` | `mmsg dispatch switch_keyboard_layout,<n>` (n from 1) and `mmsg watch keyboardlayout` |
| `livePower` | `cmdLock`, `cmdSuspend`, `cmdLogout`, `cmdReboot`, `cmdShutdown` (editable strings) |
| — (always) | `powerprofilesctl list/set` when power-profiles-daemon is installed (hidden otherwise) |
| — (always) | Bluetooth via BlueZ DBus when the `bluetooth` badge is enabled (Settings → Features) |

The tags, active window and Spotify are always live: they use `mmsg watch all-monitors` and MPRIS.
If `mmsg` isn't reachable, the tags fall back to a local dummy state.

## Settings
`config.json` is created next to `shell.qml` on first run. Every change in the Settings menu is
saved automatically, and hand edits hot-reload. The Settings menu covers size, theme presets and
hex colors, transparency and blur, animations, icon packs, backends, and Reset to Defaults.

## Known caveats (unverified until first run)
- On the very first start `config.json` is created; hand edits may only hot-reload after the
  next restart (the file watcher can't attach to a file that didn't exist yet).
- Menus are overlay layer windows: while one is open it holds the keyboard (typing, Escape),
  a click anywhere below the bar closes it, and clicking another bar button switches menus directly.

## Extending
Read `CLAUDE.md` (rules) and `ARCHITECTURE.md` (APIs).
- To add an **island**: create `modules/X.qml`, register it in `services/ModuleRegistry.qml`, and add its id to `layoutLeft`, `layoutCenter` or `layoutRight`.
- To add a **status badge**: create `modules/status/X.qml`, register it in `statusBadges`, and add it to `statusItems`.
- To add a **setting**: add its default in `services/ConfigDefaults.js` and a typed property in `ConfigService`'s JsonAdapter.
- To add an **icon pack**: copy `assets/icons/default/` and add the folder name to `Theme.iconPacks`.
