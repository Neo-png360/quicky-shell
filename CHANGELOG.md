# Changelog

All notable changes to **Floating Islands (quicky-shell)** are documented in this file so human contributors and AI assistants (such as Claude, Antigravity, etc.) can quickly see what changed, why it changed, and whether it has been verified.

## How to update this file (for humans & AI assistants)
Whenever you make a change to this repository, prepend a new entry under **Unreleased** (or the current date section) with:
- **Date & Author/Agent** (e.g. `2026-12-07 — Claude` or `2026-12-07 — <name>`)
- **Summary**: concise description of what changed and why
- **Files**: key files added, modified, or removed
- **Status**: `VERIFIED` (tested on a live MangoWM/Quickshell session) or `UNVERIFIED`
- **Config / Migration notes**: any new `config.json` keys, `install-deps.sh` additions, or manual steps required

---

## Unreleased

### 2026-12-07 — Initial Changelog Setup
- **Summary:** Added `CHANGELOG.md` to track all project changes for collaborators and AI assistants, and linked it from `CLAUDE.md`.
- **Files:**
  - Added `CHANGELOG.md`
  - Updated `CLAUDE.md`
- **Status:** VERIFIED (documentation only)

---

## Baseline Snapshot (as of 2026-12-07)

Current state of `quicky-shell-experimental` prior to changelog tracking (summarized from `PROGRESS.md` and codebase inspection):

### Architecture & Core
- **Entry & Bar:** `shell.qml` (imports all UI directories for Quickshell type registration), `bar/Bar.qml`, `bar/BarSection.qml`, `bar/BarIpc.qml` (`qs ipc call bar ...`).
- **Services (`services/`):** `ConfigService`, `ConfigDefaults.js`, `Theme`, `ThemePresets`, `ModuleRegistry`, `PopupService`, `MangoService`, `SpotifyService`, `AudioService` (+ `AudioCommands.js`, `audio/AudioChannel.qml`), `NetworkService` (+ `network/WiredStatus.qml`), `LayoutService`, `PowerService`, `PowerProfileService`, `BluetoothService`, `BrightnessService`, `BatteryService`, `SystemStatsService`, `AppService`, `NotificationService`, `OsdService`, `FontService`, `TimeService`.
- **Modules (`modules/`):** `SettingsButton`, `TagBar` (+ `tags/TagTile.qml`), `ActiveWindow`, `LauncherButton`, `SpotifyWidget`, `SystemStatusGroup`, `PowerButton`, and status badges (`BatteryBadge`, `BluetoothBadge`, `BrightnessBadge`, `ClockBadge`, `CpuBadge`, `GpuBadge`, `LayoutBadge`, `NetworkBadge`, `RamBadge`, `StatBadge`, `VolumeBadge`).
- **Menus (`menus/`):** `SettingsMenu` (tabs: `DimensionsTab`, `ThemeTab`, `EffectsTab`, `FeaturesTab`, `IconsTab`, `NotificationsTab`, `SystemTab`, plus `FontPicker`, `ColorRow`, `SettingsTextField`), `LauncherMenu`, `SpotifyMenu`, `LayoutMenu`, `VolumeMenu`, `BrightnessMenu`, `NetworkMenu`, `BluetoothMenu`, `BatteryMenu`, `SystemStatsMenu`, `CalendarMenu`, `PowerMenu`.
- **Overlays:** `osd/LevelOsd.qml` (click-through volume/brightness OSD), `notifications/NotificationPopups.qml` & `NotificationCard.qml`.
- **Icons:** `assets/icons/default/` and `assets/icons/minimal/` (39 SVG icons each).

### Verified Changes
- Bar loads cleanly with no warnings (apart from Qt-rebuild notice).
- Settings tabs no longer freeze (fixed-size `DropdownPopup` surface with panel resize and input mask).
- Popup-grab warning resolved.
- Live backends (`liveAudio`, `liveNetwork`, `liveLayout`, `livePower`) enabled by default; fake Wi-Fi data removed; workspace tags capped at 9.

### Unverified Changes (pending live MangoWM/Quickshell verification)
- **DropdownPopup overlay rewrite:** Switched from `xdg_popup` to full-screen transparent `PanelWindow` overlay with `WlrKeyboardFocus.Exclusive` while open, `align` / `centered` / `dim` options, and click-below-bar dismissal.
- **Keyboard layout switching:** 1-based index for `mmsg dispatch switch_keyboard_layout,<n>` and `mmsg watch keyboardlayout` listener.
- **Power profiles:** `PowerProfileService` (`powerprofilesctl`) and PowerMenu tab strip + IPC (`setPowerProfile`, `cyclePowerProfile`).
- **Ethernet, Bluetooth, System Stats (CPU/RAM/GPU), Brightness, Battery, App Launcher, OSD, Notifications:** Added services, badges, menus, IPC commands, and `FeaturesTab` toggles.
- **Fonts & Menu Shadows:** `FontService` (`fc-list` scalable Latin-only fonts), `FontMetrics` fallback to Noto Sans, and configurable `menuShadow` setting.
