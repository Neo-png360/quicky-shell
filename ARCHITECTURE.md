# #quicky — Architecture & API Contracts

Quickshell desktop shell (`#quicky`) for MangoWM (tested against the `mmsg` JSON IPC of mango 0.19.x).
`CLAUDE.md` holds the rules; this file holds the contracts. Keep both in sync.

```text
shell.qml                  ShellRoot → Variants over Quickshell.screens → bar/Bar.qml + lazy layers
bar/Bar.qml                PanelWindow per screen (transparent, top, exclusive zone = height) + lazy LevelOsd + ScreenClickCatcher
bar/BarSection.qml         Row of islands loaded by id from ModuleRegistry
bar/BarIpc.qml             IpcHandler ("bar") for keybinds & CLI control
services/                  pragma Singleton state + IPC (qmldir lists every singleton);
                           services/config/ = ConfigShare;
                           services/audio/ = AudioChannel, AudioStreams, AudioCommands.js;
                           services/network/ = NetworkCommands.js, WiredStatus;
                           services/clipboard/ = capture.sh
components/                theme-aware primitives (no service IPC, no Process)
modules/                   bar islands; modules/status/ = badges inside SystemStatusGroup;
                           modules/tags/ = TagTile delegate; modules/tray/ = TrayItemTile delegate
menus/                     DropdownPopup-rooted panels; menus/settings/, menus/start/, menus/launcher/,
                           menus/clipboard/, menus/calendar/, menus/spotify/, menus/volume/,
                           menus/notifications/, menus/tray/
dock/                      Bottom App Dock (DockLayer, DockWindow, DockItem)
keyboard/                  Built-in virtual on-screen keyboard (KeyboardLayer, KeyboardWindow, KeyboardKey, KeyboardLayouts.js)
osd/                       click-through overlay layer windows (LevelOsd: volume/brightness meter)
notifications/             notification popup window + cards (NotificationService)
widgets/                   draggable desktop / background widgets on WlrLayer.Bottom (WidgetService)
greeter/                   standalone #quicky Login Manager for greetd (own qmldir + shell.qml)
themes/                    read-only built-in JSON color/wallpaper presets (user custom themes live in config.json)
scripts/                   CLI & service helper scripts (help, config-share, screenshot, uninstall, install-greeter, bt-helper, themes, wallpaper, cava, weather, sync-*)
assets/icons/<pack>/       24×24 white SVGs, identical file names in every pack
~/.config/quicky/config.json   single shareable user settings file (settings + customThemes, schemaVersion 7)
```

Imports: always relative — `import "../services"`, `import "../components"`, `import "../menus"`.
From `modules/status/` and `menus/settings/` use `"../../services"` etc.

---

## Services (singletons)

### ConfigService (+ `services/config/ConfigShare.qml`, `scripts/config-share.sh`)
- `options` — the `JsonAdapter`; every key of `ConfigDefaults.js` (`schemaVersion: 7`, including `customThemes`) is a property (read: `ConfigService.options.barHeight`).
- `configPath` — resolved single user config path (`QUICKY_CONFIG` or `${XDG_CONFIG_HOME:-$HOME/.config}/quicky/config.json`), completely separate from the shell code directory. Auto-migrates legacy `<shell>/config.json` + custom `<shell>/themes/*.json` on first run.
- `set(key, value)` — write one setting (persists, debounced; normalizes `$HOME/...` wallpapers to `~/...`). `saveNow()` flushes immediately.
- `setColor(key, hex)` — validates `#RRGGBB`/`#AARRGGBB`, sets it, switches `themePreset` to `"Custom"`. Returns `bool`.
- `applyPreset(name)` — copies a `ThemePresets` entry into the color keys.
- `exportConfig(outPath, includePrivate)` / `importConfig(inPath, overwritePrivate)` / `copyConfigPath()`, plus `shareBusy` & `shareStatus`.
- `resetDefaults()` — restores every key from `ConfigDefaults.js` (hardware-aware for laptop badges).
- `colorKeys` — list of color setting keys. `statusBadgeShown(id)` checks both `"status"` island and `statusItems`.
- New setting = default in `services/ConfigDefaults.js` + typed property in the JsonAdapter.

> `services/qmldir` is hand-written, which disables Quickshell's automatic qmldir
> generation for that folder: **every new service must be added to `services/qmldir`.**

### Theme (derived tokens — visual code reads only this)
Geometry: `scale(0.5..2.0, from uiScale) barHeight edgeMargin islandSpacing islandPadding islandRadius barItemRadius badgeHeight badgeRadius tagRoundness(0..1) badgeSpacing badgePadding iconSize borderWidth thinBorderWidth connectIslandItems`.
(`scale` multiplies all bar, menu, radius, gap, dock, OSD, notification, and widget dimensions together via `barHeight` and `fontScale = _rawFontScale * scale`, while keeping `fontSize` bound to `badgeHeight * _rawFontScale` to avoid double-scaling. `islandRadius` and `menuRadius` support `0 px` for true square corners; `barItemRadius` styles top-bar pills independently of inner popup `badgeRadius`.)
Type: `fontFamily fontScale fontWeight fontSize menuFontSize menuFontSizeSmall menuFontSizeLarge menuFontSizeHuge`,
`requestedFont` (= `fontFamily` setting) and `fontUsable`. A font is used only if `FontService.usable()` lists it and a
`FontMetrics` probe finds sane sizes (line height, cap height, letter width at 100 px); otherwise `fontFamily` is the default font.
Menus: `windowPadding menuPadding menuSpacing menuRadius menuRowHeight menuIconSize menuWidth menuGap`.
(`windowOpacity` slider `0..1` maps to effective panel opacity `0.60..1.00`, so `0%` equals the baseline `60%` translucency.)
Colors: `islandBg menuOpacity badgeFill badgeFg textOnBadge accent sliderKnob urgent capsule capsuleFg text textDim textFaint border frostTint menuBg cardBg surface surfaceHover badgeHover badgePressed backdropDim frosted menuFrosted`.
Motion: `animEnabled durFast durNormal durSlow easing dur(ms)`.
Icons: `iconPacks iconPack iconNames iconUrlFor(pack, name)`. Helper: `contrastOn(color)` → black/white.

### FontService
`families` (sorted; from `fc-list :scalable=true:lang=en`, else `Qt.fontFamilies()` minus bitmap names), `verified`
(list came from fontconfig), `loading`, `usable(family)`, `ensureLoaded()`, `releaseList()`, `refresh()`.

### ThemePresets & ThemeStore.js
`names` (ordered list: built-in `Mockup Green`, `Cupcake`, `Nord Frost`, `Stardust`, `Black`, `White` merged with `ConfigService.options.customThemes`), `presets`, `version`, `saving`, `lastError`, `get(name)`, `wallpaperUrl(name)`, `slugFor(name)`, `existingNameFor(name)`, `saveTheme(name, opts)` (writes into `ConfigService.options.customThemes` inside `~/.config/quicky/config.json`), `reload()`, `clearError()`.

### PopupService — one open dropdown across all screens
`activeId`, `hasOpen`, `activeScreen`, `settingsTab`, `makeId(menuName, screenName)`, `isOpen(id)`, `open(id)`, `toggle(id)`, `close()`, `closeIf(id)`, `scheduleGc()`.
Every bar button/badge hosts its `DropdownPopup` inside `components/LazyMenu.qml` (`LazyLoader`) so closed menus allocate zero `PanelWindow` / Wayland swapchain / QML subtree and unload on `closed()`.
On multi-monitor setups, `bar/Bar.qml` mounts a lazy `components/ScreenClickCatcher.qml` on every monitor other than `PopupService.activeScreen` while `PopupService.hasOpen` is `true`, so clicking anywhere on another monitor immediately closes the open menu.

### TimeService & DateLocale.js
`now` (date via `SystemClock`, minute precision at rest and 1 s precision only when `clockFormat` includes unquoted `s`), `language` (`"en"` | `"ro"` from `ConfigService.options.dateLanguage`), `dayHeaders` (`["MO".."SU"]` or `["LU".."DU"]`), `format(fmt)`, `formatDate(date, fmt)`. Drives localized weekday/month names across all clocks, `CalendarMenu`, `MonthGrid`, `WeatherService`, `StartTimeCard`, `ClockWidget`, `SystemTab`, and `GreeterScreen`.

### ModuleRegistry
`islands` (id → file, including `tray` → `TrayGroup.qml`, `monitor` → `MonitorGroup.qml`, and `notifications` → `NotificationButton.qml`), `monitorBadges` (`cpu`/`ram`/`gpu`), `statusBadges` (id → file), `islandUrl(id)`, `monitorBadgeUrl(id)`, `statusBadgeUrl(id)`.

### MangoService — `mmsg watch all-monitors` (one JSON line per update)
- `available: bool` — stream connected and a snapshot parsed.
- `focusedMonitor: string`, `keyboardLayout: string` (XKB name, e.g. `"English (US)"`).
- `tagsForMonitor(screenName)` → array of `ConfigService.options.tagCount` entries (capped at 9); reacts only to tag changes (`_tagsRev`), never window title churn.
- `activeTitleForMonitor(screenName)` → reacts only to title/appid changes (`_titlesRev`).
- `switchTag(screenName, tagIndex)` — `view,<n>,0` on the focused monitor, else `viewcrossmon,<n>,^<screen>$`.
- `cycleTag(screenName, delta)` — wraps `1..tagCount` forward/backward on `screenName || focusedMonitor` (used by `Super+Tab` / `Super+Shift+Tab`).
- `dispatch(command)` — raw `mmsg dispatch <command>`.

### SpotifyService — MPRIS, Spotify only
`available isPlaying title artist album artUrl position length canSeek canGoNext canGoPrevious canTogglePlaying volume volumeSupported player`
(`position`/`length` in seconds). Methods: `setMenuOpen(open)` (gates 1 s position timer to open menu), `togglePlaying() next() previous() seek(seconds) setVolume(v)` — `seek` is ABSOLUTE.
`menus/spotify/SpotifyTrackCard.qml` renders the album artwork as a circular vinyl disc with a center spindle hole that rotates smoothly via `FrameAnimation` while playing (shared by both `menus/SpotifyMenu.qml` and `widgets/SpotifyWidget.qml`).

### AudioService — inert local state unless `liveAudio`
Backend: `audioBackend` setting (`auto|pipewire|pulseaudio`); auto picks the first working tool found.
Commands/parsers live in `services/audio/AudioCommands.js`; endpoints use `services/audio/AudioChannel.qml`
and per-application playback/capture streams use `services/audio/AudioStreams.qml` (preferring `pactl` when
available for rich app names/icons, with pure `wpctl` stream fallback).
- `live backendSetting backend streamBackend backendLabel availableBackends detecting`
- Output: `volume(0..1) muted deviceName outputs:[{id,name,active}] outputStreams:[{id,name,icon,volume,muted}]` · `setVolume(v) changeVolume(delta) toggleMute() setDefaultOutput(id) setOutputStreamVolume(id,v) toggleOutputStreamMute(id)`
- Input: `inputAvailable inputVolume inputMuted inputName inputs:[{id,name,active}] inputStreams:[{id,name,icon,volume,muted}]` · `setInputVolume(v) toggleInputMute() setDefaultInput(id) setInputStreamVolume(id,v) toggleInputStreamMute(id)`
- `setMenuOpen(open) setBackend(name) refreshDevicesSoon() redetect()` (device & per-app stream lists poll only while a sound menu is open)

### NetworkService — multi-backend (`NetworkManager` nmcli, `iwd` iwctl, or `wpa_supplicant` wpa_cli)
`live` (defaults to `true`) `backend("nm"|"iwd"|"wpa"|"none") backendLabel conflictWarning wifiEnabled connected ssid strength(0..100) networks:[{ssid,strength,secure,active}] scanning busy`
· `redetect() setMenuOpen(open) setWifiEnabled(b) toggleWifi() scan() connect(ssid) disconnect() refresh()`.
Command builders & parsers live in `services/network/NetworkCommands.js`. Runs hardware rescans on a dedicated non-blocking `scanProc` with progressive multi-pass result refreshes (`1.4 s`, `2.8 s`, `4.2 s`) so 2.4/5/6 GHz AP sweeps populate reliably without blocking radio/list reads.
Wired: `wiredConnected wiredName` from `services/network/WiredStatus.qml` (sysfs; `nmcli` runs only when `backend === "nm"`). `NetworkBadge` shows `ethernet` while wired.

### BrightnessService — `brightnessctl` (backlight class)
`available brightness(0..1) device` · `setBrightness(v)` (throttled 80 ms, min 1 %) `changeBrightness(delta) refresh()`.
Disabled by default on desktop PCs; probes lazily when enabled or invoked via IPC. Badge `status/BrightnessBadge.qml` (scroll ±5 % + OSD), menu `BrightnessMenu`.

### BatteryService — UPower (`Quickshell.Services.UPower`, DBus)
`available` (laptop battery present) `percent(0..100)` `charging full onBattery low(<=15 %) watts health icon stateText timeText`.
Disabled by default on desktop PCs (`install.sh` enables it automatically on laptops). Badge `status/BatteryBadge.qml`, menu `BatteryMenu`.

### OsdService — which level meter to flash
`active kind("volume"|"brightness") screenName hideAfter` · `show(kind, screenName)`.
Rendered by `osd/LevelOsd.qml`, hosted lazily by `bar/Bar.qml`.

### AppService — DesktopEntries
`apps` (sorted, visible) · `search(query, limit)` `launch(entry)` `iconSource(entry)` `releaseCache()`. Island `modules/LauncherButton.qml` (id `launcher`), menu `LauncherMenu`.

### NotificationService — `NotificationServer` (`Quickshell.Services.Notifications`)
Server lives in a `LazyLoader` active only while `notificationsEnabled`.
`enabled dnd popups history maxPopups` · `dismiss(n) expire(n) clearAll() removeHistory(id) clearHistory() sendTest() timeoutMs(n) iconSource(n) formatBody(body)`.
Bar island `modules/NotificationButton.qml` (id `notifications`) opens `menus/NotificationMenu.qml` (sharing `menus/notifications/NotificationHistoryList.qml` with `StartNotificationsPage.qml`).

### TrayService — `Quickshell.Services.SystemTray` (StatusNotifierItem over DBus)
`model items count hasItems` · `labelFor(item) subtitleFor(item) needsAttention(item) contains(item)`.
Island `modules/TrayGroup.qml` (id `tray`), tiles `modules/tray/TrayItemTile.qml`, shared lazy `menus/TrayMenu.qml`.

### SystemStatsService — /proc + sysfs (FileView) + `scripts/gpu-stats.sh` (AMD `amdgpu` & NVIDIA `nvidia-smi`)
`cpu` (0..100) `cpuThreads cpuTemp` (°C via 1-shot sysfs `hwmon`/`thermal_zone` discovery + in-process `FileView`) `ram` (0..100) `ramUsedGiB ramTotalGiB gpuAvailable gpuSleeping gpuMemUsedMiB gpuMemTotalMiB gpuTemp gpuName interval`
· `acquire(kind) release(kind)` (`cpu|ram|gpu|all`); it polls only while acquired, every `statsInterval` ms.
GPU: `scripts/gpu-stats.sh` checks `/sys/bus/pci/drivers/nvidia/*/power/runtime_status` first (skipping `nvidia-smi` while suspended or unbound) and detects AMD iGPUs/dGPUs (`0x1002` / `amdgpu`) directly from `/sys/class/drm/card*/device` (`gpu_busy_percent`, VRAM/GTT memory, `hwmon` edge/junction temp, cached `lspci` name), preferring awake discrete GPUs and falling back to an awake AMD iGPU on hybrid laptops while NVIDIA sleeps.
Badges: `modules/status/StatBadge.qml` (base, `kind`) → `CpuBadge RamBadge GpuBadge` (ids `cpu ram gpu`),
menu `menus/SystemStatsMenu.qml` (menu name `monitor`, aliases `cpu ram gpu`).

### BluetoothService — BlueZ over DBus (`Quickshell.Bluetooth`) + `scripts/bt-helper.sh`
`available enabled blocked discovering busyAddress adapter devices connectedDevices connected connectedName`
· `setMenuOpen(open) setEnabled(b) toggle() scan() stopScan() toggleScan() toggleDevice(d) forgetDevice(d) stateText(d)`.
Always stops HCI inquiry discovery before pairing or connecting, runs `scripts/bt-helper.sh` with a persistent `NoInputNoOutput` BlueZ default agent (`trust` + `pair` + `connect`) so A2DP/HFP audio endpoints authorize cleanly without dropping after 2–3 s, and calls `AudioService.refreshDevicesSoon()` on connect.

### LayoutService — placeholder unless `liveLayout` (MangoWM) and mmsg is reachable
`live layouts:[{label,xkb}] currentIndex currentLabel reportedLayout fromMango` · `switchTo(index) next()`.

### PowerService — dry-run unless `livePower`
`live actions:[{id,label,icon,confirm}]` (ids `lock suspend logout reboot shutdown`) · `run(id) commandFor(id)`. Exposed via `menus/PowerOverlay.qml` (`Super+P` or Start Menu power button).

<<<<<<< HEAD
### PowerProfileService — TLP (`tlpctl` / `tlp-pd`) with `powerprofilesctl` fallback
`available` (false → UI hidden; CLI/daemon missing) `profile profiles:[ids low→high] degraded backend:("TLP"|"PPD"|"") shortLabels labels descriptions icons label icon`
· `setMenuOpen(open) set(id) cycle() refresh()`. Ids: `power-saver balanced performance` (`labels`: `"Power Efficient"`, `"Balanced"`, `"Performance"`). Prefers `tlpctl list/set` (`tlp-pd`),
falling back to `powerprofilesctl`; polls every 15 s only while `BatteryMenu` or `PowerProfileMenu` is open, `set` is
optimistic and re-reads 700 ms later. Island `modules/PowerProfileIsland.qml` (id `powerProfile`, placed before `notifications` in `layoutRight`, auto-hides when unavailable; right-click or scroll cycles), menu `menus/PowerProfileMenu.qml` (menu name `powerProfile`). IPC: `quicky ipc call bar setPowerProfile <id>` / `cyclePowerProfile` / `toggleMenu powerProfile`.
=======
### PowerProfileService — TLP (`tlpctl` / `tlp-pd`) with `powerprofilesctl` & `busctl` fallback
`available profile profiles degraded backend shortLabels` · `setMenuOpen(open) set(id) cycle() refresh()`.
>>>>>>> 979efd7 (fix(power): add busctl D-Bus fallback for power-profiles-daemon)

### CursorService — XCursor discovery & MangoWM pointer sync (`scripts/sync-cursor.sh`)
`themes` (`[{ id, label }]`) `loading currentTheme cursorSize middleClickScroll syncKey` · `ensureLoaded() refresh() setTheme(id) setSize(px) setMiddleClickScroll(on)`.
Writes `~/.config/mango/cfg/quicky-cursor.conf` (`cursor_theme`, `cursor_size`, plus `disable_middle_paste=1`, `mouse_scroll_method=4`, `mouse_scroll_button=274` when `middleClickScroll` is enabled), syncs `~/.icons/default/index.theme`, GTK 3/4 `settings.ini`, and `gsettings`, and reloads MangoWM. UI lives in `menus/start/StartCursorSection.qml` (between `Theme` and `Widgets` in `StartThemePage.qml`).


### Additional Helper Singletons
- `CavaService`: refcounted (`acquire()` / `release()`) live audio visualizer stream (`scripts/cava-stream.sh`).
- `ClipboardService`: RAM-only Wayland text + image history (`wl-paste` + `services/clipboard/capture.sh`).
- `WeatherService` (+ `services/WeatherApi.js`, `scripts/fetch-json.sh`): Open-Meteo current + 5-day forecast localized via `DateLocale.js`.
- `WallpaperService` (+ `scripts/set-wallpaper.sh`): applies theme preset + wallpaper via `swaybg`.
- `SystemInfoService`: fastfetch-style static host/OS/kernel/WM/package counts + `/proc/uptime` for `StartHomePage`.
- `MangoThemeService` (+ `scripts/sync-mango-theme.sh`): syncs `syncMangoBorders` colors AND `superTabWorkspaceScroll` (`SUPER,Tab` / `SUPER+SHIFT,Tab`) into `~/.config/mango/cfg/quicky-theme.conf`.
- `GreeterSyncService` (+ `scripts/sync-greeter-theme.sh`): syncs palette, wallpaper, `dateLanguage`, `greeterMonitor`, `greeterAutoLogin` (`[initial_session]` in `/etc/greetd/config.toml`), and `greeterDefaultUser` to `/var/lib/quicky-greeter`.

### WidgetRegistry & WidgetService — Draggable Desktop / Background Widgets (`widgets/`)
- `WidgetRegistry`: maps widget `type` ids (`"clock"`, `"spotify"`, `"monitor"`) to metadata and QML files.
- `WidgetService` (+ `services/WidgetLayout.js`): normalized `[0..1]` per-screen coordinates and scales.

### DockService & Bottom App Dock (`dock/`)
- `DockService`: persisted `dockMode` (`"off" | "start" | "always"`), `dockApps`, `dockIconSize`; `shownOnScreen(screenName)` returns `false` while `KeyboardService` is visible on that screen.
- `dock/{DockLayer,DockWindow,DockItem}.qml` + `menus/start/StartDockPage.qml`.

### Tablet-Laptop / 2-in-1 Services & Virtual Keyboard (`keyboard/`)
- `TouchService` (+ `scripts/detect-touch.sh`, `scripts/sync-mango-tablet.sh`): rootless detection of touchscreens (`/sys/class/input` bitmasks + `mmsg get all-devices`), IIO accelerometers, convertible DMI chassis (`30–32`), internal panel (`eDP-*`/`LVDS-*`/`DSI-*`), and helper binaries (`monitor-sensor`, `wlr-randr`, `wtype`, `ydotool`). When a touchscreen or convertible is present, atomically syncs `touch_enable`, `touch_enable_mouse_emulation`, `device_rule=type:touch,monitor:<output>`, and `switchbind=tablet_on/tablet_off` into `~/.config/mango/cfg/quicky-tablet.conf`. Exposes `probed hasTouchscreen touchDevices primaryDevice hasAccelerometer isConvertible tabletMode internalOutput targetOutput enabled mouseEmulation synced statusText` · `refresh() setTabletMode(on) toggleTabletMode() setTouchEnabled(on) setMouseEmulation(on) setTargetOutput(name) syncMango()`.
- `RotationService`: accelerometer auto-rotation via `monitor-sensor --accel` (`iio-sensor-proxy`) and `wlr-randr --output <out> --transform <normal|90|180|270>` (watcher runs strictly while `enabled` is true; 250 ms debounce; backoff on exit). Exposes `enabled orientation outputName sensorAvailable randrAvailable available manualAvailable statusText` · `normalizeOrientation(raw) setEnabled(on) toggle() setOrientation(raw) reset()`.
- `KeyboardBacklightService`: keyboard LED backlight control via `brightnessctl` (`leds` class, `*kbd_backlight*`) and sysfs `FileView`. Handles both stepped (`max <= 10`, e.g. 0–3) and continuous backlights; allows `0` (off). Exposes `available level(0..1) rawValue maxBrightness device stepped` · `setRaw(n) setLevel(v) changeLevel(delta) toggle() refresh()`. Also rendered in `menus/start/StartBrightnessSliders.qml`, `menus/BrightnessMenu.qml`, and `osd/LevelOsd.qml` (`kind === "kbd-backlight"`).
- `KeyboardService` & `keyboard/{KeyboardLayer,KeyboardWindow,KeyboardKey,KeyboardLayouts.js}`: built-in themed virtual on-screen keyboard lazily mounted in `shell.qml` only while `visible`. Renders on `WlrLayer.Overlay` with `WlrKeyboardFocus.None` so tapping keys never steals focus from the active app or `DropdownPopup`; adapts between landscape (5-row laptop layout with number row, modifiers, arrows) and portrait (compact layout), plus a symbols/F-keys layer, press-and-hold auto-repeat, and double-tap Shift → CapsLock. Injects keys via `wtype` (preferred, using MangoWM's `wlr_virtual_keyboard_manager_v1`), `ydotool type` fallback, or direct insertion into a registered Quicky `TextInput` (`SearchField`, `SettingsTextField`, `ThemeSaveBox`) when neither tool is installed. Opens manually (Start Menu `Keyboard` tile / IPC) or automatically when tapping a shell text input with touch/stylus (or in tablet mode, governed by `oskAutoShow`).
- IPC (`bar/BarIpc.qml`): `kbdBacklightUp`, `kbdBacklightDown`, `toggleKbdBacklight`, `toggleAutoRotate`, `setOrientation <name>`, `toggleKeyboard`, `showKeyboard`, `hideKeyboard`, `setTabletMode <on|off|toggle>`.

---

## Components
- `IslandContainer` — root of every island (`screenName`, `barWindow`, `shown`, `padding`, `spacing`, `square`, `connectedPill`). When `Theme.connectIslandItems` is `true`, multi-item islands (`SystemStatusGroup`, `MonitorGroup`) collapse outer island padding/gap into one continuous pill.
- `PillBadge` — uses `Theme.barItemRadius` (and `radius: 0` when `connected` inside a connected island pill).
- `ThemedIcon` — `name color size pack asyncLoad cachePixmap`.
- `DropdownPopup` — full-screen transparent overlay `PanelWindow` (`panelWidth`, `topOffset`, `align`, `centerX`, `centered`, `dropFromTop`, `dim`, `handlesTab`, `footer`, `showFooter`). `StartMenu` sets `dropFromTop: true` so it slides down from the top bar.
- `ScreenClickCatcher` — lightweight overlay `PanelWindow` on non-active monitors that calls `PopupService.close()` on click when a popup is open on another screen.
- `LazyMenu`, `StyledText`, `MenuButton`, `MenuCard`, `MenuBanner`, `CircleIconButton`, `ThemedSlider` / `SliderRow`, `ThemedSwitch` / `SwitchRow`, `SectionHeader`, `SectionBar`, `TabStrip`, `FrostSheen`, `menus/volume/AudioStreamSection`.
- Menu names in use: `start settings launcher spotify clipboard layout volume brightness network bluetooth battery monitor calendar powerProfile notifications powerOverlay tray`.

## Module contract
```qml
import QtQuick
import "../services"
import "../components"
import "../menus"

IslandContainer {
    id: root
    PillBadge { id: btn; icon: "bell"; square: true
        onClicked: menu.toggle() }
    LazyMenu {
        id: menu; menuName: "notifications"; screenName: root.screenName
        popup: Component { NotificationMenu { menuName: menu.menuName; screenName: root.screenName; anchorItem: btn; barWindow: root.barWindow } }
    }
}
```

## Icon names (must exist in every pack; keep `Theme.iconNames` in sync)
`settings apps search spotify prev play pause next speaker speaker-low speaker-mute mic mic-mute brightness wifi wifi-low wifi-off ethernet bluetooth bluetooth-off battery-full battery-half battery-low battery-charging cpu ram gpu clipboard keyboard kbd-backlight rotate rotate-lock calendar power power-saver power-balanced power-performance lock reboot logout suspend chevron-left chevron-right check refresh close bell dashboard dock monitor paintbrush cursor weather-sun weather-moon weather-partly weather-cloud weather-fog weather-rain weather-snow weather-storm`
