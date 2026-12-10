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

### 2026-12-10 — Antigravity: Unify all bar-island popups to match Calendar (Time & Date) & Power card theme
- **Summary:**
  - Added shared `components/MenuBanner.qml` (Badge-fill top hero card with circular icon medallion, bold title, dim subtitle, and optional right-side readout/custom leading) and `components/CircleIconButton.qml` (circular outlined icon button with optional spin animation, matching `CalendarMenu` and `WeatherCard`).
  - Upgraded `components/SectionHeader.qml` to the bold uppercase inline-hairline header style from `PowerMenu` & `CalendarMenu` (with optional `trailing` control slot, keeping `showLine: false` compatible), unifying all Settings tabs and menu cards automatically.
  - Restyled every remaining bar-island popup (`VolumeMenu`, `BrightnessMenu`, `BatteryMenu`, `BluetoothMenu`, `NetworkMenu`, `LayoutMenu`, `ClipboardMenu`, `LauncherMenu`, `SystemStatsMenu`, `TrayMenu`, `SettingsMenu`) plus `PowerOverlay` to use the top `MenuBanner` + `MenuCard`-grouped sections layout while preserving all existing lifecycle holds, wheel-scroll settings, keyboard shortcuts, and two-click confirmations.
- **Files:** `components/{MenuBanner,CircleIconButton,SectionHeader}.qml`, `menus/{VolumeMenu,BrightnessMenu,BatteryMenu,BluetoothMenu,NetworkMenu,LayoutMenu,ClipboardMenu,LauncherMenu,SystemStatsMenu,TrayMenu,SettingsMenu,PowerOverlay}.qml`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via full repo audit (all QML `< 200` lines, 0 unresolved types, balanced delimiters, 0 raw hex, 0 `Process` in UI QML).

### 2026-12-10 — Antigravity: Prevent accidental slider wheel scroll, Start Menu auto-focus search bar, Tab switching & multi-manager package counts
- **Summary:**
  1. **No accidental slider scrolling:** Disabled mouse-wheel scrolling on `ThemedSlider` / `SliderRow` by default (`wheelEnabled: false`, rejecting wheel events with `event.accepted = false` so parent `Flickable` pages scroll cleanly without moving sliders); kept opt-in `wheelEnabled: true` only on standalone `VolumeMenu` and `BrightnessMenu` sliders.
  2. **Start Menu main-page app search bar:** Added optional frosted floating `footer` island in `DropdownPopup.qml` and created `menus/start/StartSearchBar.qml`, shown exclusively below Start Menu's main (`home`) tab (hidden on all other tabs). Auto-focuses immediately on `Super` / open so typing searches installed apps right away (`↑`/`↓` to pick, `Enter` to launch & close).
  3. **All system packages in fastfetch:** Updated `SystemInfoService.qml` to count all installed package managers (`pacman` / `dpkg` / `rpm`, `flatpak` apps matching fastfetch, `snap`, `brew`, `nix`) on the `Packages` line (e.g., `649 (pacman), 7 (flatpak)`).
  4. **Keyboard `Tab` / `Shift+Tab` tab switching:** Forwarded `Tab` / `Backtab` from `SearchField.qml` to `DropdownPopup.tabRequested(backwards)` and wired `StartMenu.cycleTab()` so pressing `Tab` (or `Shift+Tab`) cycles smoothly through all Start Menu tabs even while a search box is focused.
- **Files:** `components/{ThemedSlider,SliderRow,SearchField,DropdownPopup,SectionBar}.qml`, `menus/{StartMenu,VolumeMenu,BrightnessMenu}.qml`, `menus/start/{StartSearchBar,StartThemePage}.qml`, `services/SystemInfoService.qml`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via full repo audit (all 152 QML files `< 200` lines, 0 unresolved types, balanced delimiters, 0 raw hex) and live shell test of multi-manager package counting.

### 2026-12-10 — Antigravity: Bottom App Dock + Start Menu Dock editor tab
- **Summary:**
  - **Bottom App Dock (`dock/`):** Added a sleek frosted floating dock at the bottom center of the screen (`dock/{DockLayer,DockWindow,DockItem}.qml`, managed by `services/DockService.qml` and lazily mounted in `shell.qml` so it uses zero RAM when off or empty). Renders rounded square app tiles matching the user's sketch with hover lift/scale, floating app-name tooltips, and smooth slide-up/down animations.
  - **Visibility modes & Start Menu click-through:** Supports `"off"`, `"start"` (shown only when Start Menu is open on that monitor), and `"always"` (always shown at the bottom of the screen). Added an exact `Intersection.Subtract` click-through cutout in `components/DropdownPopup.qml` so dock icons remain directly clickable & hoverable even while Start Menu is open, and reserved dock clearance in panel height clamping.
  - **Start Menu Dock tab (next to Theme):** Added a `dock` icon to both icon packs (`assets/icons/{minimal,default}/dock.svg` + `Theme.iconNames`), wired `Dock` left of `Theme` in `menus/start/StartNavBar.qml` and `menus/StartMenu.qml`, and built `menus/start/StartDockPage.qml` (visibility `TabStrip`, tile size slider, reorderable/removable pinned app strip, and live searchable app picker across installed desktop entries).
- **Files:** `assets/icons/{minimal,default}/dock.svg` (added), `services/DockService.qml` (added), `dock/{DockLayer,DockWindow,DockItem}.qml` (added), `menus/start/{StartDockPage,DockPinnedStrip}.qml` (added), `services/{ConfigDefaults.js,ConfigService.qml,Theme.qml,qmldir}`, `menus/start/StartNavBar.qml`, `menus/StartMenu.qml`, `components/DropdownPopup.qml`, `shell.qml`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via full repo audit (all QML `< 200` lines, balanced delimiters, 0 raw hex, 53/53 icon parity, 70/70 config key parity, `shell.qml` imports, and `DockService` unit checks).

### 2026-12-10 — Antigravity: Fix widget boot/persistence bug, add System Monitor widget, switch laptops to TLP, Mockup Green default, Bluetooth badge off & installer auto-run
- **Summary:**
  1. **Widget boot visibility & persistence fix:** Fixed `WidgetLayout.buildState()` checking `Array.isArray(rawList)` on `ConfigService.options.desktopWidgets`, which returned `false` on Qt 6 `QVariantList` wrappers loaded from `config.json` (causing widgets to disappear on boot and after every 400 ms config reload). Added `WidgetLayout.toArray()`, deterministic `ConfigDefaults.toPlain()`/`snapshot()`, `ConfigService.configLoaded` signal, immediate `saveNow()` flushes for discrete widget actions, and a v5 self-heal migration if an existing `config.json` had `"desktopWidgets": []`.
  2. **System Monitor desktop widget:** Added frosted `widgets/MonitorWidget.qml` (registered as `"monitor"` in `WidgetRegistry.qml`) showing live CPU (% + °C + threads), RAM (% + GiB), and NVIDIA GPU (% + °C + VRAM / Sleeping, auto-hidden without NVIDIA) with balanced `SystemStatsService.acquire/release`.
  3. **Bluetooth bar button off by default:** Removed `"bluetooth"` from default `statusItems` in `ConfigDefaults.js` and `install.sh` fresh laptop defaults (leaving `bluetooth.service` untouched and Start Menu's Bluetooth tab active; toggleable anytime in Settings → Features).
  4. **Auto-run after install:** `install.sh` now automatically starts (or restarts) Quicky in the background when run from a graphical session (`WAYLAND_DISPLAY`/`DISPLAY`, non-TTY), and skips cleanly when run from a TTY.
  5. **Laptop TLP (`tlp` + `tlp-pd`):** Replaced `power-profiles-daemon` with `tlp` + `tlp-pd` in `install.sh` (stops/disables `power-profiles-daemon.service` when switching, prompts to enable `tlp.service` + `tlp-pd.service`, tracked in `.quicky-manifest` for clean uninstall) and upgraded `PowerProfileService.qml` to auto-detect `tlpctl` first with `powerprofilesctl` fallback.
  6. **Mockup Green default theme + wallpaper:** Changed default theme across `ConfigDefaults.js`, `greeter/GreeterTheme.qml`, `scripts/install-greeter.sh`, and `scripts/help.sh` to `"Mockup Green"` with `themeWallpaper: "assets/wallpapers/green.png"` so fresh installs immediately load the Mockup Green theme & wallpaper.
- **Files:** `widgets/MonitorWidget.qml` (added), `services/{WidgetLayout.js,ConfigDefaults.js,ConfigService.qml,WidgetService.qml,WidgetRegistry.qml,PowerProfileService.qml}`, `menus/{PowerMenu,BatteryMenu}.qml`, `greeter/GreeterTheme.qml`, `scripts/{install-greeter.sh,help.sh}`, `install.sh`, `README.md`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via Node unit tests (simulating Qt `QVariantList` wrappers + `ConfigDefaults.migrate()` + `PowerProfileService` `tlpctl`/`powerprofilesctl` parser) and full repository audit.

### 2026-12-10 — Antigravity: Pre-share code review, memory/CPU optimizations & dead-code cleanup
- **Summary:** Completed a full repository audit (286 files) before sharing:
  - **Memory & CPU optimizations:** Added `cache: false` to wallpaper previews in `menus/start/StartThemePage.qml`, the Cupcake mascot in `menus/start/StartHomePage.qml` (with native-capped `sourceSize`), and the login wallpaper in `greeter/GreeterScreen.qml` so decoded pixmaps release immediately on unload; replaced the 1 s polling `Timer` in `greeter/GreeterScreen.qml` with minute-precision `SystemClock` (60× fewer wakeups); added an in-process `FileView` probe in `services/GreeterSyncService.qml` so machines without Quicky Login Manager never fork `bash scripts/sync-greeter-theme.sh` on startup or slider edits.
  - **Dead-code & hygiene cleanup:** Added missing `"monitor"` and `"paintbrush"` icons to `Theme.iconNames` (all 52 icons now preview in Settings → Icons); replaced the last raw `#000000` in `components/DropdownPopup.qml` with `Theme.backdropDim`; removed unused `Theme.badgeDisabled`, `TimeService.setSecondsActive`, `PowerService.lastAction`, `MangoService.{activeAppIdForMonitor,setOption}`, `AudioService.{changeInputVolume,setInputMuted}`, and `WidgetService.isTypeEnabled`; added null guard on `Quickshell.screens` loop in `greeter/shell.qml`; added optional `curl` to `install.sh` `DEPS` for ultra-minimal Arch installs.
- **Files:** `menus/start/{StartThemePage,StartHomePage}.qml`, `greeter/{GreeterScreen,shell}.qml`, `services/{GreeterSyncService,Theme,TimeService,PowerService,MangoService,AudioService,WidgetService}.qml`, `components/DropdownPopup.qml`, `install.sh`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via full-repo audit (143 QML files `< 200` lines, 0 raw hex in UI QML, 0 unused imports, 52/52 icon parity, `ConfigDefaults` ↔ `ConfigService` parity, `bash -n`, and balanced braces).

### 2026-12-10 — Antigravity: Spotify desktop widget, CPU temp, spotless barebone uninstall, `quicky help` TUI, PC defaults & conflict-free Wi-Fi
- **Summary:**
  1. **Spotify desktop widget:** Added `widgets/SpotifyWidget.qml` (registered in `WidgetRegistry.qml` as `interactive: true, frosted: true`) mirroring the 3-card `SpotifyMenu` with a taller Cava visualizer (`barHeight: 76 * fontScale` via configurable `CavaVisualizer.barHeight`) and frosted compositor blur in `LockedWidgetWindow.qml`.
  2. **Start Menu CPU temperature:** Added 1-shot sysfs `hwmon`/`thermal_zone` sensor discovery + zero-fork `FileView` reading (`cpuTemp`) in `services/SystemStatsService.qml`, showing CPU `°C` in `menus/start/StartStatsRow.qml` (matching GPU) and appending it to `menus/SystemStatsMenu.qml`.
  3. **Zero-trace barebone `quicky uninstall`:** Fixed `.floating-islands` marker detection in `scripts/uninstall.sh`, added install-manifest tracking (`.quicky-manifest` + `/var/lib/quicky-greeter/install-manifest`) in `install.sh` and `scripts/install-greeter.sh` recording ONLY packages/services Quicky itself installed/enabled and any prior login manager, and upgraded `scripts/uninstall.sh` to stop Quicky-spawned `swaybg`, remove empty `~/.config/mango/cfg`, `/etc/greetd`, `~/.config/quickshell`, and Quickshell cache/state/runtime folders when empty, restore bare TTY boot when no DM existed prior, disable Quicky-enabled services, and optionally `pacman -Rns` ONLY Quicky-installed packages (never touching preinstalled programs).
  4. **`quicky help` TUI:** Added `scripts/help.sh` matching `install.sh`'s framed TUI with live shell/theme/greeter status, CLI commands, IPC actions, and default MangoWM keybinds (routed from `quicky help`, `-h`, and `--help`).
  5. **Desktop PC laptop-feature defaults:** Disabled `battery` and `brightness` in default `statusItems` (`ConfigDefaults.js`, `schemaVersion: 4`), skipped startup `brightnessctl` fork when disabled (`BrightnessService.qml`), made `ConfigService.resetDefaults()` hardware-aware, and added one-time `schemaVersion < 4` PC/laptop adjustment in `install.sh`.
  6. **Conflict-free Wi-Fi (`NetworkManager` + `iwd`):** Extracted `services/network/NetworkCommands.js` and upgraded `NetworkService.qml` to auto-detect whichever daemon is actually running (`NetworkManager` via `nmcli` or `iwd` via `iwctl`), stop running `nmcli` in `WiredStatus` when not on NetworkManager, surface explicit `conflictWarning` notices in `NetworkMenu`, `StartNetworkPage`, and `SystemTab` when competing daemons (`NetworkManager` + `iwd` without `wifi.backend=iwd`, `iwd` + `wpa_supplicant`, or `NetworkManager` + `dhcpcd`) are both active, and updated `install.sh` to skip installing `networkmanager` whenever another network daemon is already active.
- **Files:** `widgets/SpotifyWidget.qml` (added), `services/network/NetworkCommands.js` (added), `scripts/help.sh` (added), `menus/spotify/CavaVisualizer.qml`, `widgets/LockedWidgetWindow.qml`, `services/{WidgetRegistry,SystemStatsService,ConfigService,BrightnessService,NetworkService}.qml`, `services/ConfigDefaults.js`, `menus/{SystemStatsMenu,NetworkMenu}.qml`, `menus/start/{StartStatsRow,StartNetworkPage}.qml`, `menus/settings/SystemTab.qml`, `scripts/{install-greeter.sh,uninstall.sh}`, `install.sh`, `README.md`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live Arch/MangoWM); verified via `bash -n`, strict QML `< 200`-line/Theme-token/brace audit, `NetworkCommands.js` & `ConfigDefaults.js` Node unit tests, `scripts/help.sh` execution test, and full barebone sandboxed `install-greeter.sh` + `uninstall.sh` end-to-end tests.

### 2026-12-10 — Antigravity: Move desktop widget controls into Start Menu Theme tab & animate Start Menu
- **Summary:** Moved desktop widget controls out of Bar Settings (`menus/settings/WidgetsTab.qml` removed, `menus/SettingsMenu.qml` restored to 7 tabs) into Start Menu's Theme tab (`menus/start/StartThemePage.qml` + `StartWidgetsSection.qml`), separated cleanly by a top `"Theme"` bar and a `"Widgets"` bar below the wallpaper grid inside a unified scrollable view. Made Start Menu feel fluid and tactile with directional slide+fade+scale tab transitions and smooth animated panel height morphing (`menus/StartMenu.qml`), a sliding `Theme.badgeFill` active pill and `OutBack` icon feedback in `menus/start/StartNavBar.qml`, hover/tap animations on the Cupcake mascot & Sound controls (`StartHomePage.qml`), hover lift & border/icon animations on quick toggles (`StartQuickToggles.qml`) and notification preview (`StartNotifPreview.qml`), and subtle hover wallpaper zoom on theme cards (`StartThemePage.qml`) — all event-driven (zero idle CPU cost) and honoring `Theme.animEnabled` / `Theme.animationSpeed`.
- **Files:** `menus/start/StartWidgetsSection.qml` (added), `menus/settings/WidgetsTab.qml` (removed), `menus/{SettingsMenu,StartMenu}.qml`, `menus/start/{StartThemePage,StartNavBar,StartHomePage,StartQuickToggles,StartNotifPreview}.qml`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via `< 200`-line QML audit, Theme-token / no-raw-hex / no-Process / brace-balance checks, and icon existence check.

### 2026-12-10 — Antigravity: Add draggable Desktop / Background Widgets framework & Clock test widget
- **Summary:** Prepared the shell for extensible draggable background widgets on `WlrLayer.Bottom` (above `swaybg` wallpaper, below all windows) and added a login-screen-style Clock test widget (`widgets/ClockWidget.qml`, driven by shared `TimeService.now` with zero extra timers and zero-FBO offset text shadow). Added `WidgetRegistry` + `WidgetService` + pure `WidgetLayout.js` (resolution-independent normalized `[0..1]` coordinates, multi-monitor `Primary`/`All`/per-monitor routing, and structurally stable per-screen ID lists so dragging/scaling never recreates delegates). `widgets/DesktopWidgetsLayer.qml` switches via `LazyLoader` between **Unlocked mode** (`WidgetsEditCanvas` + `DraggableWidgetFrame` + `WidgetToolbar` for native-refresh dragging, 10 px magnetic center-snap guides bypassed with `Shift`, and hover scale/reset/lock pill) and **Locked mode** (`LockedWidgetWindow`, tightly sized click-through per-widget `PanelWindow`s with minimal VRAM & damage), unloading completely when disabled. Added a dedicated **Widgets** tab in Bar Settings (`menus/settings/WidgetsTab.qml`, auto-populated from `WidgetRegistry`) and IPC hooks (`toggleWidgets`, `toggleWidgetsLock`, `resetWidgets` in `bar/BarIpc.qml`).
- **Files:** `services/{WidgetRegistry.qml,WidgetService.qml,WidgetLayout.js}` (added), `widgets/{DesktopWidgetsLayer,LockedWidgetWindow,WidgetsEditCanvas,DraggableWidgetFrame,WidgetToolbar,ClockWidget}.qml` (added), `menus/settings/WidgetsTab.qml` (added), `services/{ConfigDefaults.js,ConfigService.qml,qmldir}`, `menus/SettingsMenu.qml`, `bar/BarIpc.qml`, `shell.qml`, `ARCHITECTURE.md`.
- **Status:** UNVERIFIED (live MangoWM/Quickshell); verified via automated `WidgetLayout.js` & `ConfigDefaults.js` unit tests, `< 200`-line QML check, Theme-token / no-raw-hex / no-Process UI audit, `services/qmldir` & `shell.qml` import parity checks, and icon existence check.
- **Config / Migration notes:** New persisted keys in `config.json` (`desktopWidgetsEnabled: true`, `desktopWidgetsLocked: false`, `desktopWidgets: [{ id: "clock-1", type: "clock", screen: "", x: 0.5, y: 0.14, scale: 1.0, enabled: true }]`); existing configs inherit defaults automatically.

### 2026-12-09 — Antigravity: Add `quicky uninstall` command for full removal
- **Summary:** Added `quicky uninstall` (backed by `scripts/uninstall.sh`, staged to a self-cleaning temp script by the `quicky` launcher so it can safely remove both `$INSTALL_DIR` and `/usr/local/bin/quicky`). Shows a framed removal plan with confirmation (`-y`/`--yes` to skip, `--keep-config` to back up `config.json`), stops any running Quicky instance, removes MangoWM `quicky-*.conf` files & `source` lines from `config.conf`, removes Quicky Login Manager (`greetd`) files/drop-in/config (restoring any `config.toml.bak-*`, disabling `greetd.service`, and offering to re-enable any other detected display manager like SDDM/GDM/LightDM), removes per-user greeter logs, and safely deletes the shell folder & CLI wrapper without touching system packages.
- **Files:** `scripts/uninstall.sh` (added), `install.sh`, `README.md`.
- **Status:** UNVERIFIED (live Arch/MangoWM); verified via `bash -n` and sandboxed end-to-end tests (`UNINSTALL_ROOT`) covering full uninstall, `--keep-config`, backup restoration, MangoWM `config.conf` preservation, and foreign-directory safety guards.

### 2026-12-09 — Antigravity: Fix high-refresh monitor "Input not supported" in greetd greeter
- **Summary:** Stopped merging desktop `monitor_rule` refresh-rate overrides (`/var/lib/quicky-greeter/monitors.conf`) into the greeter's MangoWM instance (`greeter/launch.sh`) and cleaned up any stale `monitors.conf` in `scripts/sync-greeter-theme.sh`, since driving a high-refresh DisplayPort panel (e.g. `180 Hz`) in the greeter right across `greetd`'s `KD_TEXT` VT handoff can leave the monitor scaler stuck on "Input not supported"; also set `WLR_SCENE_DISABLE_DIRECT_SCANOUT=1` in `greeter/launch.sh` for reliable multi-monitor greeter presentation while keeping login-monitor selection (`loginMonitor` / Start Menu Display tab) working cleanly.
- **Files:** `greeter/launch.sh`, `scripts/{sync-greeter-theme.sh,install-greeter.sh}`, `services/GreeterSyncService.qml`, `menus/start/StartDisplayPage.qml`.
- **Status:** UNVERIFIED (live multi-monitor DP-3 180Hz boot); verified via `bash -n`, QML `< 200`-line check, and `sync-greeter-theme.sh` / `install-greeter.sh` sandbox verification.

### 2026-12-09 — Antigravity: Wayland-only greetd, monitor-mode sync & Start Menu Display tab
- **Summary:** Switched Quicky Login Manager to Wayland-only (dropped X11/`xsessions`/`startx` from `greeter/list-env.sh`, `greeter/launch-session.sh`, and `greeter/GreeterAuth.qml`) and tightened login handoff latency (zero-Python fast path for plain `Exec=` commands, direct `SIGTERM` to `QUICKY_GREETER_MANGO_PID` in `greeter/run-qs.sh`, 2-stage unblur-then-fade in `GreeterScreen.qml`, and `150ms` startup wallpaper restore in `WallpaperService.qml`). Added recursive MangoWM `monitor_rule`/`monitorrule` sync from `~/.config/mango/` into `/var/lib/quicky-greeter/monitors.conf` (`scripts/sync-greeter-theme.sh` + `greeter/launch.sh`) so greeter and desktop match refresh rate & resolution without monitor resync flicker. Added `greeterMonitor` setting (`ConfigDefaults.js`, `ConfigService.qml`, `GreeterSyncService.qml`, `greeter/GreeterTheme.qml`, reactive screen matching in `greeter/shell.qml`, and `LoginCard.qml` focus handoff) plus a new Start Menu Display tab (`menus/start/StartDisplayPage.qml`) with a `monitor.svg` icon in both icon packs placed left of Notification Center in `StartNavBar.qml`.
- **Files:** `assets/icons/{minimal,default}/monitor.svg` (added), `menus/start/StartDisplayPage.qml` (added), `menus/start/StartNavBar.qml`, `menus/StartMenu.qml`, `services/{ConfigDefaults.js,ConfigService.qml,GreeterSyncService.qml,WallpaperService.qml}`, `scripts/{sync-greeter-theme.sh,install-greeter.sh}`, `greeter/{shell,GreeterTheme,GreeterAuth,GreeterScreen,LoginCard}.qml`, `greeter/{list-env.sh,launch.sh,launch-session.sh,run-qs.sh}`.
- **Status:** UNVERIFIED (live multi-monitor greetd boot); verified via `bash -n`, icon-pack parity (52 icons), QML `< 200`-line/no-raw-hex/no-Process UI audit, ConfigDefaults↔ConfigService parity, recursive MangoWM monitor-rule extraction tests, and Wayland-only `greetd` launch simulation tests.

### 2026-12-09 — Antigravity: Fix greetd post-login TTY flash / bounce-back loop
- **Summary:** Fixed `GreeterAuth.qml` passing `["/bin/sh", "-c", "exec ..."]` to `Greetd.launch()` — because `greetd`'s worker joins `cmd` with spaces without quoting and feeds it into `/bin/sh -c "exec ..."`, nested `/bin/sh -c exec mango` ran a no-op `exec` and exited immediately back to the greeter. Added `greeter/launch-session.sh` (installed to `/usr/share/quicky-greeter/launch-session.sh` by `scripts/install-greeter.sh`) invoked with POSIX-quoted args, handling Wayland & X11 (`startx`) sessions, full colon-separated `XDG_CURRENT_DESKTOP`, DRM release wait, persistent logging to `~/.local/state/quicky-greeter/session.log`, and surfacing fresh startup failures right inside the login card (`last-error` via `list-env.sh`); also parked greeter compositor stdout/stderr off VT1 (`launch.sh`) and scoped MangoWM teardown to the exact `QUICKY_GREETER_MANGO_PID` (`run-qs.sh`).
- **Files:** `greeter/launch-session.sh` (added), `greeter/{GreeterAuth.qml,list-env.sh,launch.sh,run-qs.sh}`, `scripts/install-greeter.sh`.
- **Status:** UNVERIFIED (live greetd boot); verified via `bash -n`, QML `< 200`-line check, and an 8-case Python harness replicating `greetd/src/session/worker.rs`'s `cmd.join(" ")` + `/bin/sh -c` execution, error capture, stale-error expiry, and sandboxed `install-greeter.sh`.

### 2026-12-09 — Antigravity: Quicky Login Manager (`greetd`) with blurred theme wallpaper & DM switcher
- **Summary:** Added a standalone Quickshell `greetd` login screen (`greeter/`, with all singletons & UI components registered in `greeter/qmldir`) matching the user's sketch (top `TIME` + `date`, centered frosted login card with `Session type:`, `Username:`, `Password:`, and bottom-left Power menu) using `Quickshell.Services.Greetd` PAM auth and `QtQuick.Effects.MultiEffect` to keep the active theme's wallpaper blurred until login succeeds (smoothly unblurring right before `Greetd.launch()`); added live theme/wallpaper sync (`GreeterSyncService` + `scripts/sync-greeter-theme.sh` → `/var/lib/quicky-greeter/`), `scripts/install-greeter.sh` (detects & disables competing login managers like SDDM/GDM/LightDM/Ly, installs `greetd` + Plymouth DRM drop-in + MangoWM greeter config), interactive prompt in `install.sh`, and `quicky greeter` / `quicky greeter-preview` commands.
- **Files:** `greeter/{shell,GreeterScreen,GreeterTheme,GreeterAuth,GreeterIcon,LoginCard,SessionPickerRow,PowerPopover}.qml`, `greeter/{qmldir,list-env.sh,launch.sh,run-qs.sh}`, `services/GreeterSyncService.qml`, `services/qmldir`, `shell.qml`, `scripts/{install-greeter.sh,sync-greeter-theme.sh}`, `install.sh`, `README.md`.
- **Status:** UNVERIFIED (live greetd/VT boot); verified via QML `< 200`-line/style audit, `bash -n`, `greeter/list-env.sh` session/user parser test, `sync-greeter-theme.sh` test, and sandboxed `install-greeter.sh` DM detection/disable/config test.

### 2026-12-09 — Antigravity: Wallpaper reboot restore, curl Weather fix, Cupcake wallpaper & Calendar-styled PowerMenu
- **Summary:** Fixed wallpaper restore across reboot by flushing `config.json` immediately (`ConfigService.saveNow()`), reacting to `currentWallpaper` changes, waiting 1s after boot so MangoWM outputs & `autostart.conf` settle before `swaybg` handoff, and retrying on early boot failure; switched `WeatherService` from QML `XMLHttpRequest` to system `curl` (`scripts/fetch-json.sh` with IPv4 fallback & clean HTTP/TLS errors), added 4-provider IP geolocation fallback (`get.geojs.io` → `ipwho.is` → `ipapi.co` → `ip-api.com`), startup pre-fetch (`shell.qml`), and auto-retry on first-load errors; replaced Cupcake wallpaper with `assets/wallpapers/cupcake.png` (removing `pink.png` + migrating legacy path); restyled `PowerMenu` to match `CalendarMenu` (top `Theme.badgeFill` banner + `MenuCard` sections with hairline headers).
- **Files:** `services/{ConfigService,WallpaperService,WeatherService}.qml`, `services/{ConfigDefaults,ThemeStore,WeatherApi}.js`, `scripts/fetch-json.sh`, `shell.qml`, `menus/PowerMenu.qml`, `themes/cupcake.json`, `assets/wallpapers/cupcake.png`, `assets/wallpapers/pink.png` (removed).
- **Status:** UNVERIFIED (live MangoWM); verified via QML `< 200`-line/style audit, WeatherApi/ThemeStore/ConfigDefaults Node tests, and local HTTP mock tests for `scripts/fetch-json.sh`.

### 2026-12-09 — Antigravity: Start Menu bottom nav bar, Bluetooth tab & Theme/Wallpaper (`swaybg`) tab
- **Summary:** Moved `StartMenu` navigation from the left sidebar (`StartSidebar` removed) to a full-width bottom bar (`StartNavBar`) with Power on the left corner and `Theme > Notifications > Bluetooth > Sound > Wi-Fi > Main` on the right; added `StartBluetoothPage` (2-card layout mirroring `StartNetworkPage`), `StartThemePage` (2-column grid of theme cards with matching wallpapers under `assets/wallpapers/{green,blue,sdc,pink}.png`), `WallpaperService` + `scripts/set-wallpaper.sh` (flicker-free `swaybg -m fill` handoff + persisted `themeWallpaper`), `"wallpaper"` metadata in `themes/*.json` / `ThemeStore.js` / `ThemePresets.qml`, `paintbrush.svg` in both icon packs, and optional `swaybg` in `install.sh` + `README.md`.
- **Files:** `menus/StartMenu.qml`, `menus/start/{StartNavBar,StartBluetoothPage,StartThemePage,StartHomePage}.qml`, `menus/start/StartSidebar.qml` (removed), `services/{WallpaperService,ThemePresets,ConfigService}.qml`, `services/{ThemeStore,ConfigDefaults}.js`, `services/qmldir`, `shell.qml`, `scripts/set-wallpaper.sh`, `themes/{mockup-green,nord-frost,stardust,cupcake}.json`, `assets/wallpapers/{green,blue,sdc,pink}.png`, `assets/icons/{default,minimal}/paintbrush.svg`, `install.sh`, `README.md`.
- **Status:** UNVERIFIED (live MangoWM/swaybg); verified via QML `< 200`-line/style audit, ConfigDefaults↔ConfigService parity, ThemeStore/themes/*.json wallpaper tests, icon-pack parity (51 icons), `bash -n`, and mock-`swaybg` handoff test.

### 2026-12-09 — Antigravity: Interactive decorated `install.sh` with consent prompts & error checks
- **Summary:** Reworked `install.sh` with framed UTF-8/ASCII banners, color-coded dependency table (auto-degrading cleanly without TTY or with `--no-color`/`NO_COLOR`), upfront numbered installation plan, explicit user agreement before installing missing packages (`[a/r/s/q]` or `[y/s/q]`, ignoring already-installed packages) and before writing files (`[y/N]`, skipped during `quicky update` via `--update` unless new deps are missing), plus comprehensive error checks (`ERR`/`INT` traps, stray `install.sh` source validation & safe cleanup guards, trailing-slash normalization, `wireplumber` skipping fallback `libpulse`, virtual-provides `pacman -T` fallback, `qs` `< 0.3.0` + Qt mismatch checks, graceful package-manager/systemd/sudo failure handling, and broader MangoWM `source` deduplication).
- **Files:** `install.sh`, `README.md`.
- **Status:** UNVERIFIED (live Arch/MangoWM); verified via `bash -n` and a 12-scenario mock-pacman/paru sandbox test suite.

### 2026-12-09 — Antigravity: 2-card Notification layout & muted `Cupcake` theme preset
- **Summary:** Reworked `NotificationCard` (and `StartNotificationsPage` history items) into two inset rounded cards inside the outer frosted frame: top `Theme.badgeFill` pill (program icon + Source + close) and bottom `Theme.cardBg` text card; added the muted `Cupcake` preset (`themes/cupcake.json` + `ThemeStore.js`) matched to the cupcake mascot without overly bright colors.
- **Files:** `notifications/NotificationCard.qml`, `menus/start/StartNotificationsPage.qml`, `themes/cupcake.json`, `services/ThemeStore.js`.
- **Status:** UNVERIFIED (live MangoWM); verified via ThemeStore/themes/*.json tests, visual preview, and QML `< 200`-line audit.

### 2026-12-09 — Antigravity: Start Menu (Cupcake mascot + sidebar) & Badge-fill Notification popups
- **Summary:** Added `StartMenu` with left icon sidebar (Dashboard, Network, Sound, Notification Center, Power), Cupcake mascot (`assets/mascot-cupcake.png`) + fastfetch `SystemInfoService`, compact Wi-Fi/Ethernet & Bluetooth quick toggles, thicker Sound slider & Notification Center jump card, CPU/RAM/GPU cards, simple 2-card Network page, and Notification Center history + DND in `NotificationService`; opened via `SUPER` tap (`bindr=SUPER,Super_L,spawn,quicky ipc call bar toggleMenu start` added to `quicky-quickshell.conf`) or clicking the current workspace/window display (`ActiveWindow` / active `TagBar` dot); styled `NotificationCard` with a `Theme.badgeFill` top header bar matching the shell.
- **Files:** `assets/mascot-cupcake.png`, `assets/icons/{default,minimal}/{bell,dashboard}.svg`, `services/{Theme,NotificationService,SystemInfoService}.qml`, `services/qmldir`, `shell.qml`, `components/MenuCard.qml`, `notifications/NotificationCard.qml`, `menus/StartMenu.qml`, `menus/start/{StartSidebar,StartHomePage,StartQuickToggles,StartNotifPreview,StartStatsRow,StartNetworkPage,StartAudioPage,StartNotificationsPage}.qml`, `bar/{Bar,BarIpc}.qml`, `modules/{ActiveWindow,TagBar}.qml`, `install.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via `bash -n`, icon-pack parity (50 icons), `SystemInfoService` shell probe, `install.sh` keybind append test, and QML `< 200`-line audit.

### 2026-12-09 — Antigravity: `MenuCard`s across Settings & Network + 3-card Spotify popup with Cava
- **Summary:** Wrapped all Bar Settings tabs in `MenuCard`s (`Size`: 3, `Theme`: 2, `Effects`: 2, `Icons`: 1, `Features`: 4, `Notify`: 2, `System`: 3) and `NetworkMenu` in 2 `MenuCard`s (top Ethernet/Wi-Fi status + toggle, bottom networks list or `"Wi-Fi is off"`); lifted `Theme.surface` slightly over `Theme.cardBg` so controls inside cards stay crisp; reworked `SpotifyMenu` into 3 `MenuCard`s (top header + `SpotifyVolumePill` + album cover/metadata, playtime scrubber + transport buttons, and bottom `CavaVisualizer`) backed by on-demand `CavaService` + `scripts/cava-stream.sh` (auto PipeWire/PulseAudio, optional `cava` added to `install.sh`).
- **Files:** `services/{Theme,CavaService}.qml`, `services/qmldir`, `shell.qml`, `scripts/cava-stream.sh`, `install.sh`, `menus/NetworkMenu.qml`, `menus/SpotifyMenu.qml`, `menus/spotify/{SpotifyTrackCard,SpotifyControlsCard,SpotifyVolumePill,CavaVisualizer}.qml`, `menus/settings/{DimensionsTab,ThemeTab,EffectsTab,IconsTab,FeaturesTab,NotificationsTab,SystemTab}.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via bash/mock-cava stream tests and QML `< 200`-line & style audit.

### 2026-12-09 — Antigravity: Hidden launcher fallback, `Card background` color, Noctalia-style Calendar + Weather
- **Summary:** Added centered `LauncherMenu` fallback in `Bar.qml` (`Super+D`) when the bar launcher island is hidden; added `colorCardBg` (`Card background` in Settings → Theme & matching colors in all `themes/*.json`) + `MenuCard` for inner cards across floating windows; redesigned `CalendarMenu` + `MonthGrid` in Noctalia's 3-card layout (Badge-fill top date banner, Calendar card with circular Active-highlight today badge, and clean `WeatherCard` with 5-day Open-Meteo forecast & 8 weather icons in both packs); added privacy-first `WeatherService` + `WeatherApi.js` (off by default, opt-in IP geolocation or `/Continent/Country/City` prompt in `install.sh` and **Settings → System**).
- **Files:** `bar/Bar.qml`, `components/MenuCard.qml`, `services/{ConfigDefaults.js,ConfigService.qml,Theme.qml,ThemeStore.js,WeatherApi.js,WeatherService.qml,qmldir}`, `themes/{mockup-green,nord-frost,stardust}.json`, `menus/{CalendarMenu,SystemStatsMenu}.qml`, `menus/calendar/{MonthGrid,WeatherCard}.qml`, `menus/settings/{FeaturesTab,ThemeTab,SystemTab}.qml`, `assets/icons/{default,minimal}/weather-*.svg`, `install.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via WeatherApi/ThemeStore/config-parity Node tests, `bash -n`, icon-pack parity, and QML `< 200`-line audit.

### 2026-12-09 — Antigravity: External `themes/` folder & in-UI "Save theme as"
- **Summary:** Moved built-in presets into standalone JSON files under `themes/` (`mockup-green.json`, `nord-frost.json`, `stardust.json`) loaded and saved via `scripts/themes.sh` + `services/ThemeStore.js` + `ThemePresets`; added `ThemeSaveBox` under **Settings → Theme → Colors** (shown only when colors differ from saved themes, expanding a name box + Save button below it) and preserved custom `themes/*.json` files in `install.sh` during `quicky update`.
- **Files:** `themes/{mockup-green,nord-frost,stardust}.json`, `scripts/themes.sh`, `services/ThemeStore.js`, `services/ThemePresets.qml`, `menus/settings/ThemeSaveBox.qml`, `menus/settings/ThemeTab.qml`, `install.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via bash/Node sandbox load+save+install preservation tests and QML static audit.

### 2026-12-08 — Antigravity: Add `Stardust` theme preset
- **Summary:** Added the `Stardust` color preset in `services/ThemePresets.qml` (deep pine-teal islands, warm desert sand-gold badges/focus borders, mint-cloud highlights, crimson star urgent color, and starlight yellow play capsule).
- **Files:** `services/ThemePresets.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified preset key completeness and visual contrast preview over the wallpaper.

### 2026-12-08 — Antigravity: Center Spotify popup, default Wi-Fi off, distinct occupied workspace dots
- **Summary:** Added `centerX` to `DropdownPopup` and enabled it on `SpotifyMenu` so it stays permanently horizontally centered below the bar; defaulted `liveNetwork` to `false` (and `_wifiEnabled` to `false`) while keeping the Network bar icon + sysfs Ethernet detection active and letting the `NetworkMenu` Wi-Fi switch enable live Wi-Fi in one click; added `Theme.tagOccupied` (deeper, richer shade of `badgeFill`) and `Theme.tagEmpty` (dimmed `text`) in `TagTile` so occupied workspaces stand out clearly across themes.
- **Files:** `components/DropdownPopup.qml`, `menus/SpotifyMenu.qml`, `modules/SpotifyWidget.qml`, `services/ConfigDefaults.js`, `services/NetworkService.qml`, `services/network/WiredStatus.qml`, `menus/NetworkMenu.qml`, `menus/settings/SystemTab.qml`, `services/Theme.qml`, `modules/tags/TagTile.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via color-math preview, JS syntax, and QML/config static checks.

### 2026-12-08 — Antigravity: Map MangoWM `focus_color` to badge fill & drop `maximized_screen_color`
- **Summary:** Changed `MangoThemeService` to pass `colorBadgeFill` as MangoWM's `focus_color` (instead of `colorAccent`) and removed `maximized_screen_color` from `scripts/sync-mango-theme.sh` so only `focus_color`, `border_color`, and `urgent_color` are written.
- **Files:** `services/MangoThemeService.qml`, `scripts/sync-mango-theme.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via sandbox script tests and QML static check.

### 2026-12-08 — Antigravity: Fix MangoWM border color keywords (`snake_case`)
- **Summary:** Updated `scripts/sync-mango-theme.sh` to emit MangoWM's current snake_case appearance keys (`focus_color`, `border_color`, `urgent_color`, `maximized_screen_color`) instead of the removed pre-0.18 names (`focuscolor`, `bordercolor`, `urgentcolor`, `maximizescreencolor`) that triggered `Unknown keyword: focuscolor`.
- **Files:** `scripts/sync-mango-theme.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified against upstream `mangowm/mango` (`src/config/option_defs.c`, `docs/visuals/theming.md`, `assets/config.conf`) and sandbox script tests.

### 2026-12-08 — Antigravity: Sync MangoWM window border colors with Quicky theme
- **Summary:** Added `scripts/sync-mango-theme.sh` and `MangoThemeService` to sync `focuscolor`, `bordercolor`, `urgentcolor`, and `maximizescreencolor` into `~/.config/mango/cfg/quicky-theme.conf` (sourced by `quicky-quickshell.conf`) and hot-reload MangoWM via `mmsg dispatch reload_config`, with a `Sync window borders` toggle (`syncMangoBorders`) in Settings → Theme.
- **Files:** `scripts/sync-mango-theme.sh`, `services/MangoThemeService.qml`, `services/qmldir`, `services/ConfigDefaults.js`, `services/ConfigService.qml`, `shell.qml`, `menus/settings/ThemeTab.qml`, `install.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via sandbox script/reload tests and QML/config static audit.

### 2026-12-08 — Antigravity: Detect active PulseAudio vs PipeWire server in Auto mode
- **Summary:** Probed `pactl info` + `wpctl get-volume` (with 1 s timeout) in `AudioCommands.detectCommand` so `Auto` picks PulseAudio immediately when native PulseAudio is running (or `wpctl` is inactive), counted exit-0 unparsed volume output as failure for runtime fallback rotation, re-detected on menu open if failed, and skipped installing `wireplumber` in `install.sh` when `pactl` is already present.
- **Files:** `services/AudioCommands.js`, `services/audio/AudioChannel.qml`, `services/AudioService.qml`, `install.sh`.
- **Status:** UNVERIFIED (live MangoWM); verified via 7 mocked live-detection scenarios and static audit.

### 2026-12-08 — Antigravity: Fix PipeWire (`wpctl`) audio device list & auto-fallback
- **Summary:** Replaced `LC_ALL=C` with `LC_ALL=C.UTF-8` on `wpctl`/`nmcli` processes (GLib `g_print` turned `wpctl status` tree chars into `?`, causing `No devices found`), broadened `parseDevices`/`parseName` (including GLib `?` fallback, `Filters` audio sinks/sources, and fallback name keys), stopped `nameProc` from overwriting active device names, set `Process.command` explicitly on launch, added hung-process timeout + stderr logging, and added automatic `pulseaudio` fallback when `wpctl` fails in `auto` mode.
- **Files:** `services/AudioCommands.js`, `services/audio/AudioChannel.qml`, `services/AudioService.qml`, `services/NetworkService.qml`, `services/network/WiredStatus.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via Node.js parser/pipeline tests and QML static audit.

### 2026-12-08 — Antigravity: Memory/CPU optimizations and bug fixes
- **Summary:** Removed per-icon GPU FBO layers (`ThemedIcon`), skipped 100 px default-font probe, unloaded `fc-list` buffer/list when `FontPicker` closes, gated audio/brightness/network/layout/power-profile polling on visible badges or open menus, replaced brightness/wired polling forks with in-process sysfs `FileView`, and fixed TrayMenu first-open grace timer, list selection clamping, FontPicker scroll/bounds, cold-start brightness IPC, and clipboard clear race.
- **Files:** `components/ThemedIcon.qml`, `components/LazyMenu.qml`, `components/DropdownPopup.qml`, `bar/Bar.qml`, `services/{ConfigService,Theme,FontService,BrightnessService,PowerProfileService,AudioService,NetworkService,LayoutService,SystemStatsService,ClipboardService}.qml`, `services/{audio/AudioChannel,network/WiredStatus}.qml`, `menus/{PowerMenu,BatteryMenu,TrayMenu,ClipboardMenu,LauncherMenu,settings/FontPicker}.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via QML/shell static audit.

### 2026-12-08 — Antigravity: Auto-create MangoWM config in `install.sh`
- **Summary:** `install.sh` now creates `~/.config/mango/cfg/quicky-quickshell.conf` (autostart + keybinds, preserved if already present) and appends `source = ./cfg/quicky-quickshell.conf` to `~/.config/mango/config.conf` once.
- **Files:** `install.sh`.
- **Status:** VERIFIED via sandbox install/re-run tests.

### 2026-12-08 — Antigravity: Universal login-free `quicky update`
- **Summary:** Switched `quicky update` to prefer anonymous HTTPS tarball downloads (`curl` / `wget`) with non-interactive `git` fallback (`GIT_TERMINAL_PROMPT=0`), preserving repo/branch without `.git` and never prompting for credentials.
- **Files:** `install.sh`, `README.md`.
- **Status:** VERIFIED via sandbox HTTP + fallback tests.

### 2026-12-08 — Antigravity: Stronger frosted blur range (100% solid → 20% almost invisible)
- **Summary:** Mapped frosted opacity with a quadratic curve (`100%` = solid `1.0` with no blur/sheen, `20%` = `0.03` almost invisible), scaled `FrostSheen` and frosted `surface` alpha accordingly, and disabled `BackgroundEffect.blurRegion` at `100%`.
- **Files:** `services/Theme.qml`, `components/FrostSheen.qml`, `components/IslandContainer.qml`, `components/DropdownPopup.qml`, `osd/LevelOsd.qml`, `notifications/NotificationPopups.qml`, `notifications/NotificationCard.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via QML static audit.

### 2026-12-08 — Antigravity: Tray v3 relocation, separate Window opacity, centered clipboard fallback
- **Summary:** Added `schemaVersion: 3` migration moving `tray` out of `layoutRight`/`layoutCenter` to right after `tags` in `layoutLeft` (and persisting migrations on load); added separate `windowOpacity` setting/slider for floating windows; started `ClipboardService` at shell boot and added centered `ClipboardMenu` overlay when the clipboard bar widget is disabled.
- **Files:** `services/ConfigDefaults.js`, `services/ConfigService.qml`, `services/Theme.qml`, `menus/settings/EffectsTab.qml`, `menus/settings/FeaturesTab.qml`, `shell.qml`, `bar/Bar.qml`.
- **Status:** UNVERIFIED (live MangoWM); verified via QML static audit and JS migration tests.

### 2026-12-08 — Antigravity: All-window blur, bold text, empty window pill, auto-restart on update
- **Summary:** Applied frosted blur + `BackgroundEffect` to all shell windows (menus, OSD, notifications); made all UI text bold; collapsed empty active-window island into a blank power-button-style square pill; hardened system tray sizing next to tags; made `quicky update` kill and restart the shell in the background.
- **Files:** `components/FrostSheen.qml`, `services/Theme.qml`, `components/DropdownPopup.qml`, `components/IslandContainer.qml`, `osd/LevelOsd.qml`, `notifications/NotificationPopups.qml`, `notifications/NotificationCard.qml`, `modules/ActiveWindow.qml`, `modules/TrayGroup.qml`, `install.sh`, bold text in `components/` & `menus/`.
- **Status:** UNVERIFIED (live MangoWM); verified via static QML audit and `install.sh` sandbox tests.

### 2026-12-08 — Antigravity: System tray island (`TrayGroup`) next to workspace tags
- **Summary:** Added a dedicated floating System Tray island (`modules/TrayGroup.qml`, id `"tray"`) placed in `layoutLeft` right next to workspace tags (`["settings", "tags", "tray"]`). Powered by Quickshell's built-in `Quickshell.Services.SystemTray` over DBus (no external dependencies). Auto-hides cleanly when no background apps expose a tray icon. Supports left-click activation (or menu for `onlyMenu` apps), middle-click secondary action, wheel scroll forwarding, `Status.NeedsAttention` dot, and right-click themed DBusMenu popups via `QsMenuOpener` inside a single shared `LazyMenu` (`menus/TrayMenu.qml`, with checkboxes, radio items, icons, separators, and nested submenu drill-down — zero `QApplication` required and zero idle RAM). Added one-time `schemaVersion: 2` config migration so existing `config.json` files automatically gain `"tray"` next to `"tags"` without overriding later manual toggles in Settings → Features.
- **Files:** `services/TrayService.qml` (new), `services/qmldir`, `services/ModuleRegistry.qml`, `services/ConfigDefaults.js`, `services/ConfigService.qml`, `modules/TrayGroup.qml` (new), `modules/tray/TrayItemTile.qml` (new), `menus/TrayMenu.qml` (new), `menus/tray/TrayMenuRow.qml` (new), `components/DropdownPopup.qml`, `menus/settings/FeaturesTab.qml`, `shell.qml`, `ARCHITECTURE.md`, `README.md`, `CHANGELOG.md`
- **Status:** UNVERIFIED on live MangoWM/Quickshell session (verified via QML static audit, ConfigDefaults migration JS unit tests, and 1:1 `ConfigDefaults.js` ↔ `ConfigService.qml` adapter verification).
- **Config / Migration notes:** Existing `config.json` files auto-migrate once (`schemaVersion: 2`) to insert `"tray"` right after `"tags"` in `layoutLeft`. Toggle anytime under Settings → Features → Islands → System tray.

### 2026-12-08 — Antigravity: Built-in screenshot tool (`quicky screenshot`) with official-repo screen freeze (`hyprpicker`)
- **Summary:** Added a built-in Wayland screenshot helper (`scripts/screenshot.sh`) dispatched directly via `quicky screenshot [region|copy|full|all|window|edit]` (and `quicky ipc call bar screenshot <mode>`). Uses `hyprpicker` (`extra/hyprpicker`, pure wlroots-compatible, official Arch `extra` repo — no AUR/`wayfreeze` required) to freeze all displays during region selection, polls `mmsg get all-layers` to eliminate the layer z-order race with `slurp`, supports pressing the hotkey again to cancel cleanly, copies captures to `wl-clipboard` (feeding Quicky's RAM clipboard history), saves to `~/Pictures/Screenshots/`, and sends themed notifications with thumbnails via `notify-send`. Falls back cleanly to `wayfreeze` if present without `hyprpicker`, or live selection if neither is installed.
- **Files:** `scripts/screenshot.sh` (new), `install.sh`, `bar/BarIpc.qml`, `README.md`, `ARCHITECTURE.md`, `CHANGELOG.md`
- **Status:** UNVERIFIED on live MangoWM session (verified with `bash -n` and mock Wayland CLI sandbox tests).
- **Config / Migration notes:** Run `quicky update` to install `grim`, `slurp`, and `hyprpicker` from Arch `extra` and update the `quicky` launcher. Default MangoWM region-screenshot keybind (Windows-style): `bind=SUPER+SHIFT,s,spawn,quicky screenshot`.

### 2026-12-07 — Antigravity: `install-deps.sh` → `install.sh`, installs into `~/.config/quickshell`
- **Summary:** The dependency script is now the one-shot installer (Arch-based systems only: Arch, CachyOS, ... — anything with `pacman`).
  - Renamed `install-deps.sh` → `install.sh` (`git mv`, executable bit kept). The `DEPS` table is unchanged.
  - It now installs required **and** optional packages by default (`--required` skips optional ones; `--all` is accepted and does nothing extra).
  - It then copies the project to `~/.config/quickshell` (Quickshell's default config dir, so plain `qs` runs the bar; override with `INSTALL_DIR=...`). Excludes `.git`, `.claude`, `config.json`.
  - Leftover handling: an old symlink at the target (e.g. to the former `claude quicky` dev folder) is removed (link only); a foreign existing config is moved to `~/.config/quickshell.bak-<timestamp>`, never deleted; re-running updates files and keeps the user's `config.json` (folder marked with `.floating-islands`).
  - New flags: `--deps-only`, `--check` (reports only, changes nothing), `--rebuild` (unchanged). Refuses to run as root.
  - Docs: README "Install" and "Start / stop" sections rewritten (no more hard-coded `/home/pc/Documents/claude quicky` paths); `CLAUDE.md` and `PROGRESS.md` point to `install.sh`.
- **Files:** `install.sh` (renamed from `install-deps.sh`), `README.md`, `CLAUDE.md`, `PROGRESS.md`, `CHANGELOG.md`
- **Status:** UNVERIFIED (written on Windows; not run on Arch/CachyOS). Needs a test run with `bash install.sh --check` first, then a real install.
- **Note:** target dir is `~/.config/quickshell` (no dash), not `~/.config/quick-shell`: Quickshell only loads its default config from `~/.config/quickshell`, and `qs -c <name>` also looks inside that folder.

### 2026-12-07 — Antigravity: code audit, cleanup and small fixes
- **Summary:** Static audit of the whole project against the rules in `CLAUDE.md` (no `root:/` imports, no `Process` in `modules/`/`menus/`/`components/`, `services/qmldir` lists every singleton, `ConfigDefaults.js` ↔ `ConfigService` properties match 1:1, both icon packs have identical files, every `.qml` < 200 lines, no tabs/trailing whitespace). No violations found. Changes made:
  - **Fix:** `NetworkService.setWifiEnabled()` now only flips `wifiEnabled` if the `nmcli radio wifi` command was actually started. Before, toggling Wi-Fi while another nmcli action was running showed a state that was never applied (it self-corrected only at the next 10 s poll).
  - **Cleanup:** removed leftover `// TODO: Replace command` comments in `services/NetworkService.qml` and `services/PowerService.qml` (the commands are real, not placeholders).
  - **Docs:** `ARCHITECTURE.md` — the Theme token lines (menus/colors/motion/icons) were sitting under the `FontService` heading; moved back under `Theme`.
  - **Docs:** removed stale `PopupWindow.grabFocus` references from `README.md` and `CLAUDE.md`, and the outdated "popups grab input" note in `bar/BarIpc.qml` (menus are overlay layer surfaces since the DropdownPopup rewrite).
  - **Deps:** `alacritty` (default `terminal` setting, used by the launcher for `Terminal=true` apps) was used but not listed; added it as optional in `install-deps.sh` and README Requirements, as `CLAUDE.md` requires.
- **Files:** `services/NetworkService.qml`, `services/PowerService.qml`, `bar/BarIpc.qml`, `install-deps.sh`, `README.md`, `CLAUDE.md`, `ARCHITECTURE.md`, `CHANGELOG.md`
- **Status:** UNVERIFIED (not run; reviewed statically on Windows without Quickshell). The only behavioural change is the Wi-Fi toggle ordering above.
- **Known, left unchanged:** `ConfigDefaults.js` `maxTags` is unused (the cap of 9 is hard-coded in `MangoService`/settings slider); `DropdownPopup.qml` uses literal `#000000` for the scrim/shadow; `nmcli device wifi connect <ssid>` can't prompt for a password, so new secured networks without a saved profile fail.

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
