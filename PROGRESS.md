# Progress — last updated 2026-12-06

## Done
- **Bar showing:** `shell.qml` imports every UI directory, so Quickshell registers their types. Without this the bar never showed.
- **Switching menus:** only one grabbing popup exists at a time; the old menu closes instantly and the new one opens once the old surface is gone (`PopupService.busy()`).
- **Defaults:** the user's config is now the default in `services/ConfigDefaults.js`.
- **Live backends:** `liveAudio`, `liveNetwork`, `liveLayout` and `livePower` are on by default.
- **Tags:** capped at 9.
- **Wi-Fi:** fake networks removed.
- **Settings freeze fix:** the `DropdownPopup` surface keeps a fixed size, the panel resizes inside it, and `mask: Region { item: panel }` limits input to the panel.
- **Audio:** backend auto-detect (`wpctl` / `pactl`), output + mic, backend selector in the volume menu.
- **Keyboard layout fix (UNVERIFIED):** mango had only `us` configured, so `switch_keyboard_layout` did nothing.
  Added `xkb_rules_layout = us,ro,ru` to `~/.config/mango/cfg/input.conf` (outside the project).
  `LayoutMenu` now shows "MangoWM reports: …" and flags layouts missing from the list.
  Index: mango 0.19.9's `switch_keyboard_layout,<n>` is **1-based** (0 = cycle), checked in src/dispatch/bind.c at tag 0.19.9.
  The online docs say 0-based; switching to that broke it, so it was reverted to i+1.
  The bar now also watches `mmsg watch keyboardlayout`, because a switch may not refresh `watch all-monitors`. (UNVERIFIED)
- **Power profiles (UNVERIFIED):** `services/PowerProfileService.qml` (power-profiles-daemon via `powerprofilesctl`),
  a "Power profile" TabStrip at the top of `PowerMenu` (hidden when unavailable, notes when performance is degraded),
  IPC `setPowerProfile` / `cyclePowerProfile`.
- **install.sh:** lists every external program (req/opt); `--check`, `--all`, `--rebuild`. Keep it updated.
- **Ethernet (UNVERIFIED):** `services/network/WiredStatus.qml`; the network badge shows `ethernet` while wired, and the menu shows the wired connection.
- **Tag roundness (UNVERIFIED):** the `tagRoundness` setting (0–100 %, default 100 = round), with a slider in Settings → Size → Corners.
- **Bluetooth (UNVERIFIED):** `BluetoothService` (Quickshell.Bluetooth/BlueZ), `BluetoothBadge` and `BluetoothMenu` (scan, connect, pair), IPC `toggleBluetooth`.
- **Features tab (UNVERIFIED):** turns status badges and islands on and off. The user's config.json has no `bluetooth` in statusItems, so it must be switched on there.
- **CPU / RAM / GPU usage (UNVERIFIED):** `SystemStatsService` (/proc + nvidia-smi, skips the query while the dGPU is runtime-suspended), badges `cpu ram gpu` with a shared `SystemStatsMenu`, and a refresh slider in Features (`statsInterval`). The user's config.json needs them switched on in Features.
- **Batch 2026-12-06 (all UNVERIFIED):**
  - Brightness: badge, menu and service (brightnessctl).
  - Battery: badge and menu (UPower).
  - App launcher: center island, `LauncherMenu`, `AppService`.
  - Volume/brightness meter: `osd/LevelOsd.qml` under the window title, triggered by scrolling.
  - Notifications: `NotificationService` plus `notifications/` popups.
  - IPC: volumeUp, volumeDown, toggleMute, brightnessUp, brightnessDown, clearNotifications.
  - The user's config.json needs launcher, brightness and battery switched on in Features. Noctalia's notification daemon would conflict.
  - Risky points to check first:
    - Keyboard focus in the launcher search field.
    - `mask: Region {}` click-through on the meter.
    - `UPower` percentage scale. This is avoided by using energy/capacity.
- **Menu rewrite (UNVERIFIED, high impact):** `DropdownPopup` is now an overlay layer surface (`PanelWindow`) instead of an xdg_popup.
  - Why: the bar's popups never got keyboard focus, so the clock format field and launcher search could not be typed in.
  - While open it takes exclusive keyboard focus.
  - A click below the bar closes it; the bar stays clickable.
  - New options: `align` (Left/Center/Right) and `centered`/`dim`.
  - `PopupService.busy()`/`surfaceVisible()` were removed.
  - Settings menu is flush top-left, Power menu flush top-right, and the launcher is centered on the screen with a dimmed backdrop.
- **Settings:**
  - Size tab: a font family dropdown (`FontPicker`, `Qt.fontFamilies()`, searchable).
    Rows now use the bar font, with a single preview line in the highlighted family, and X11 bitmap/glyph-only families
    (`*.pcf`, `MUTT ClearlyU …`) are filtered out. Rendering every row in its own face had flooded the log with
    "Failed to compute left/right minimum bearings" (harmless Qt warnings). (UNVERIFIED)
  - Icons tab: previews all `Theme.iconNames`.
  - New Notify tab: position, width, radius (default 14, min height so cards are never pills), timeout, count, icons, and a test button.
- **Docs:** README, ARCHITECTURE and CLAUDE.md are updated.

- **Fonts and menu borders (UNVERIFIED):**
  - `Theme` measures the chosen font (`FontMetrics`). Fonts with broken sizes or no Latin letters (Arabic Newspaper,
    Noto Sans Anatolian Hieroglyphs …) are rejected and the bar uses Noto Sans; the font picker says so in red.
  - The thick dark ring around menus was the fixed 45 % `MultiEffect` drop shadow. It is now the `menuShadow`
    setting (default 20 %, Settings → Effects → Menu shadow, 0 = off). Island borders are `borderWidth` (Effects).

- **Font list from fontconfig (UNVERIFIED):** "Arabic Newspaper" is the X11 bitmap font `misc/arabic24.pcf.gz`.
  With "Noto Sans Anatolian Hieroglyphs" chosen (no Latin letters), Qt borrowed every letter from it. That caused the warnings and the
  oversized text. New `FontService` lists only scalable fonts with Latin letters (`fc-list`); Theme refuses anything else.

## Verified by the user (2026-12-07)
- The bar loads cleanly with no warnings (apart from the Qt-rebuild notice).
- The settings tabs no longer freeze.
- The popup-grab warning is gone.

## Next
1. The user reloads mango (for the new `xkb_rules_layout`) and the bar, then checks:
   - The layout menu switches layouts and shows the right "MangoWM reports" line.
   - The power menu shows Saver / Balanced / Performance and switching changes `powerprofilesctl get`.
2. Volume/mic and Wi-Fi buttons still to be confirmed by the user.
3. Ask the user which buttons still don't work.

## Rules
- Never run anything on the user's machine. The user runs `qs` (installed to `~/.config/quickshell` by `install.sh`) and pastes the output.
