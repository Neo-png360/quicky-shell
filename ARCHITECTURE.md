# Architecture & API Contracts

Quickshell bar for MangoWM (tested against the `mmsg` JSON IPC of mango 0.19.x).
`CLAUDE.md` holds the rules; this file holds the contracts. Keep both in sync.

```text
shell.qml                  ShellRoot → Variants over Quickshell.screens → bar/Bar.qml
bar/Bar.qml                PanelWindow per screen (transparent, top, exclusive zone = height)
bar/BarSection.qml         Row of islands loaded by id from ModuleRegistry
services/                  pragma Singleton state + IPC (qmldir lists every singleton)
components/                theme-aware primitives (no service IPC, no Process)
modules/                   bar islands; modules/status/ = badges inside SystemStatusGroup;
                           modules/tags/ = TagTile delegate; modules/tray/ = TrayItemTile delegate
menus/                     DropdownPopup-rooted panels; menus/settings/ = settings tabs, menus/launcher/ = AppRow,
                           menus/tray/ = TrayMenuRow (QsMenuOpener DBusMenu entries)
osd/                       click-through overlay layer windows (LevelOsd: volume/brightness meter)
notifications/             notification popup window + cards (NotificationService)
widgets/                   draggable desktop / background widgets on WlrLayer.Bottom (WidgetService)
scripts/                   standalone CLI helpers invoked via `quicky` (screenshot.sh)
assets/icons/<pack>/       24×24 white SVGs, identical file names in every pack
config.json                auto-created on first run (FileView + JsonAdapter)
```

Imports: always relative — `import "../services"`, `import "../components"`, `import "../menus"`.
From `modules/status/` and `menus/settings/` use `"../../services"` etc.

---

## Services (singletons)

### ConfigService
- `options` — the `JsonAdapter`; every key of `ConfigDefaults.js` is a property (read: `ConfigService.options.barHeight`).
- `set(key, value)` — write one setting (persists, debounced).
- `setColor(key, hex)` — validates `#RRGGBB`/`#AARRGGBB`, sets it, switches `themePreset` to `"Custom"`. Returns `bool`.
- `applyPreset(name)` — copies a `ThemePresets` entry into the color keys.
- `resetDefaults()` — restores every key from `ConfigDefaults.js`.
- `colorKeys` — list of color setting keys.
- File: `Quickshell.shellPath("config.json")`, created on first run, hand edits hot-reload.
- New setting = default in `services/ConfigDefaults.js` + typed property in the JsonAdapter.

> `services/qmldir` is hand-written, which disables Quickshell's automatic qmldir
> generation for that folder: **every new service must be added to `services/qmldir`.**

### Theme (derived tokens — visual code reads only this)
Geometry: `barHeight edgeMargin islandSpacing islandPadding islandRadius badgeHeight badgeRadius tagRoundness(0..1) badgeSpacing badgePadding iconSize borderWidth menuShadow(0..1)`.
Type: `fontFamily fontScale fontWeight fontSize menuFontSize menuFontSizeSmall menuFontSizeLarge menuFontSizeHuge`,
`requestedFont` (= `fontFamily` setting) and `fontUsable`. A font is used only if `FontService.usable()` lists it and a
`FontMetrics` probe finds sane sizes (line height, cap height, letter width at 100 px); otherwise `fontFamily` is the default font.
Menus: `menuPadding menuSpacing menuRadius menuRowHeight menuIconSize menuWidth menuGap`.
Colors: `islandBg menuOpacity badgeFill badgeFg accent urgent capsule capsuleFg text textDim textFaint border frostTint menuBg cardBg surface surfaceHover badgeHover badgePressed backdropDim frosted`.
Motion: `animEnabled durFast durNormal durSlow easing dur(ms)`.
Icons: `iconPacks iconPack iconUrl(name) iconUrlFor(pack, name)`. Helper: `contrastOn(color)` → black/white.

### FontService
`families` (sorted; from `fc-list :scalable=true:lang=en`, else `Qt.fontFamilies()` minus bitmap names), `verified`
(list came from fontconfig), `loading`, `usable(family)`, `refresh()`.

### ThemePresets
`names` (ordered list), `presets` (name → color map), `get(name)`.

### PopupService — one open dropdown across all screens
`activeId`, `settingsTab`, `makeId(menuName, screenName)`, `isOpen(id)`, `open(id)`, `toggle(id)`, `close()`, `closeIf(id)`, `scheduleGc()`.
Every bar button/badge hosts its `DropdownPopup` inside `components/LazyMenu.qml` (`LazyLoader`) so closed menus allocate zero `PanelWindow` / Wayland swapchain / QML subtree and unload on `closed()`.

### TimeService
`now` (date via `SystemClock`, minute precision at rest and 1 s precision only when `clockFormat` includes `s`), `format(fmt)`.

### ModuleRegistry
`islands` (id → file, including `tray` → `TrayGroup.qml` and `monitor` → `MonitorGroup.qml`), `monitorBadges` (`cpu`/`ram`/`gpu`), `statusBadges` (id → file), `islandUrl(id)`, `monitorBadgeUrl(id)`, `statusBadgeUrl(id)`.

### MangoService — `mmsg watch all-monitors` (one JSON line per update)
- `available: bool` — stream connected and a snapshot parsed.
- `monitors: var` — `{ "<name>": { name, active, tagNum, activeTags:[int], tagsByIndex:{...}, title, appId, keyboardLayout } }`.
- `focusedMonitor: string`, `keyboardLayout: string` (XKB name, e.g. `"English (US)"`).
- `tagsForMonitor(screenName)` → array of `ConfigService.options.tagCount` entries (capped at 9); reacts only to tag changes (`_tagsRev`), never window title churn.
- `activeTitleForMonitor(screenName)` → reacts only to title/appid changes (`_titlesRev`).
- `switchTag(screenName, tagIndex)` — `view,<n>,0` on the focused monitor, else `viewcrossmon,<n>,^<screen>$`.
- `dispatch(command)` — raw `mmsg dispatch <command>`.

### SpotifyService — MPRIS, Spotify only
`available isPlaying title artist album artUrl position length canSeek canGoNext canGoPrevious canControl canTogglePlaying volume volumeSupported player`
(`position`/`length` in seconds). Methods: `setMenuOpen(open)` (gates 1 s position timer to open menu), `togglePlaying() next() previous() seek(seconds) setVolume(v)` — `seek` is ABSOLUTE.

### AudioService — inert local state unless `liveAudio`
Backend: `audioBackend` setting (`auto|pipewire|pulseaudio`); auto picks the first tool found
(`wpctl` → pipewire, `pactl` → pulseaudio). Commands/parsers live in `services/AudioCommands.js`;
each endpoint is a `services/audio/AudioChannel.qml` helper (sink = output, source = input).
- `live backendSetting backend backendLabel availableBackends detecting`
- Output: `volume(0..1) muted deviceName outputs:[{id,name,active}]` · `setVolume(v) changeVolume(delta) setMuted(b) toggleMute() setDefaultOutput(id)`
- Input: `inputAvailable inputVolume inputMuted inputName inputs:[{id,name,active}]` · `setInputVolume(v) changeInputVolume(delta) setInputMuted(b) toggleInputMute() setDefaultInput(id)`
- `setMenuOpen(open) setBackend(name) refresh() redetect()` (device lists populated only while `VolumeMenu` is open)

### NetworkService — multi-backend (`NetworkManager` nmcli or `iwd` iwctl; off unless `liveNetwork`)
`live backend("nm"|"iwd"|"none") backendLabel wifiDevice conflictWarning wifiEnabled connected ssid strength(0..100) networks:[{ssid,strength,secure,active}] scanning busy`
· `redetect() setMenuOpen(open) setWifiEnabled(b) toggleWifi() scan() connect(ssid) disconnect() refresh()`.
Command builders & parsers live in `services/network/NetworkCommands.js`. Auto-detects whichever daemon is active without conflicting with preinstalled stacks, and populates `conflictWarning` if competing daemons (`NetworkManager` + `iwd` without `wifi.backend=iwd`, `iwd` + `wpa_supplicant`, or `NetworkManager` + `dhcpcd`) are running simultaneously.
Wired: `wiredConnected wiredName` from `services/network/WiredStatus.qml` (sysfs every 5 s; `nmcli` runs only when `backend === "nm"`). NetworkBadge shows `ethernet` while wired.

### BrightnessService — `brightnessctl` (backlight class)
`available brightness(0..1) device` · `setBrightness(v)` (throttled 80 ms, min 1 %) `changeBrightness(delta) refresh()`.
Disabled by default on desktop PCs (skipped at startup when `brightness` badge is off); probes lazily when enabled or invoked via IPC. Badge `status/BrightnessBadge.qml` (scroll ±5 % + OSD), menu `BrightnessMenu`.

### BatteryService — UPower (`Quickshell.Services.UPower`, DBus)
`available` (laptop battery present) `percent(0..100)` (energy/capacity) `charging full onBattery low(<=15 %) watts health icon stateText timeText`.
Disabled by default on desktop PCs (`install.sh` enables it automatically on laptops). Badge `status/BatteryBadge.qml` (`shown` = available), menu `BatteryMenu` (details + power-profile tabs).

### OsdService — which level meter to flash
`active kind("volume"|"brightness") screenName hideAfter` · `show(kind, screenName) hide()`.
Rendered by `osd/LevelOsd.qml`, a click-through overlay layer window hosted by `modules/ActiveWindow.qml`
and positioned under that island. VolumeBadge / BrightnessBadge scroll and the IPC media functions (`volumeUp volumeDown toggleMute
brightnessUp brightnessDown`) call `show`.

### AppService — DesktopEntries
`apps` (sorted, visible) · `search(query, limit)` (ranked) `launch(entry)` (Terminal=true apps use
`ConfigService.options.terminal`, `$TERMINAL`, `xdg-terminal-exec`, or any installed terminal) `iconSource(entry)`. Island `modules/LauncherButton.qml` (id `launcher`),
menu `LauncherMenu` (+ `menus/launcher/AppRow.qml`, `components/SearchField.qml`).

### NotificationService — `NotificationServer` (`Quickshell.Services.Notifications`)
Server lives in a `LazyLoader` active only while `notificationsEnabled` (one daemon per session can own the
DBus name). `enabled popups` (newest first, max 5) `count maxPopups` · `dismiss(n) expire(n) clearAll() timeoutMs(n) iconSource(n)`.
Window `notifications/NotificationPopups.qml` (top-right of the focused monitor) + `NotificationCard.qml`
(hover pauses the timeout, critical = no timeout + urgent border, actions as buttons, click = default action).

### TrayService — `Quickshell.Services.SystemTray` (StatusNotifierItem over DBus, no CLI)
`items` (`SystemTray.items.values`) `count` `hasItems` · `labelFor(item)` `subtitleFor(item)` `needsAttention(item)` `contains(item)`.
Island `modules/TrayGroup.qml` (id `tray`, placed in `layoutLeft` right after `tags`, `shown: TrayService.hasItems`), tiles `modules/tray/TrayItemTile.qml`, and one shared lazy `menus/TrayMenu.qml` (+ `menus/tray/TrayMenuRow.qml`) rendering DBusMenu entries & nested submenus via `QsMenuOpener`.

### SystemStatsService — /proc + sysfs (FileView) + `nvidia-smi`
`cpu` (0..100) `cpuThreads cpuTemp` (°C via 1-shot sysfs `hwmon`/`thermal_zone` discovery + in-process `FileView`) `ram` (0..100) `ramUsedGiB ramTotalGiB gpuAvailable gpuSleeping gpuMemUsedMiB gpuMemTotalMiB gpuTemp gpuName interval`
· `acquire(kind) release(kind)` (`cpu|ram|gpu|all`); it polls only while acquired, every `statsInterval` ms.
GPU: reads `/sys/bus/pci/drivers/nvidia/*/power/runtime_status` first and skips `nvidia-smi` while "suspended".
Badges: `modules/status/StatBadge.qml` (base, `kind`) → `CpuBadge RamBadge GpuBadge` (ids `cpu ram gpu`),
menu `menus/SystemStatsMenu.qml` (menu names `cpu ram gpu`).

### BluetoothService — BlueZ over DBus (`Quickshell.Bluetooth`, no CLI)
`available` (false = no BlueZ/adapter → "off" UI) `enabled blocked discovering adapter`
`devices` (connected → paired → name; unnamed unpaired hidden) `connectedDevices connected connectedName`
· `setEnabled(b) toggle() scan()` (20 s) `stopScan() toggleDevice(d)` (disconnect / connect / pair+trust+connect)
`forget(d) stateText(d)`. Menu `menus/BluetoothMenu.qml`, badge `modules/status/BluetoothBadge.qml`
(right click = power toggle), IPC `toggleBluetooth`.

### LayoutService — placeholder unless `liveLayout` (MangoWM) and mmsg is reachable
`live layouts:[{label,xkb}] currentIndex currentLabel` · `switchTo(index) next()`.
`reportedLayout fromMango` too. `switchTo(i)` dispatches `switch_keyboard_layout,<i+1>` (mango 0.19.9 is 1-based,
0 = cycle; verified in its source, the online docs wrongly say 0-based). The current layout is read from
`mmsg watch keyboardlayout` (pushed on every switch), falling back to the all-monitors snapshot. It only works if mango's `xkb_rules_layout`
lists the same layouts in the same order as `keyboardLayouts` (e.g. `xkb_rules_layout = us,ro,ru`).
LayoutMenu shows what MangoWM reports and flags a layout that isn't in the list.

### PowerService — dry-run unless `livePower`
`live actions:[{id,label,icon,confirm}]` (ids `lock suspend logout reboot shutdown`) · `run(id) commandFor(id)`.

### PowerProfileService — TLP (`tlpctl` / `tlp-pd`) with `powerprofilesctl` fallback
`available` (false → UI hidden; CLI/daemon missing) `profile profiles:[ids low→high] degraded backend:("TLP"|"PPD"|"") labels shortLabels`
· `set(id) cycle() refresh()`. Ids: `power-saver balanced performance`. Prefers `tlpctl list/set` (`tlp-pd`),
falling back to `powerprofilesctl`; polls every 15 s only while PowerMenu or BatteryMenu is open, `set` is
optimistic and re-reads 700 ms later. IPC: `qs ipc call bar setPowerProfile <id>` / `cyclePowerProfile`.

### WidgetRegistry & WidgetService — Draggable Desktop / Background Widgets (`widgets/`)
- `WidgetRegistry`: maps widget `type` ids (`"clock"` → `widgets/ClockWidget.qml`, `"spotify"` → `widgets/SpotifyWidget.qml`, `"monitor"` → `widgets/MonitorWidget.qml`) to `{ label, description, file, defaultX, defaultY, defaultScale, minScale, maxScale, interactive, frosted }`; helpers `types`, `has(type)`, `meta(type)`, `widgetUrl(type)`. Adding a future widget = create `widgets/<Name>Widget.qml` + add one entry in `WidgetRegistry.widgets`.
- `WidgetService`: persisted state backed by `ConfigService.options` (`desktopWidgetsEnabled`, `desktopWidgetsLocked`, `desktopWidgets:[{ id, type, screen, x, y, scale, enabled }]`) with pure layout/normalization math in `services/WidgetLayout.js` (`toArray` handles both JS arrays and Qt `QVariantList` wrappers from `JsonAdapter`). Normalized `[0..1]` coordinates adapt cleanly across screen resolutions and font scales; per-screen ID lists (`idsForScreen`) stay structurally stable across drags/scales so delegates never recreate mid-drag.
- `widgets/DesktopWidgetsLayer.qml` (loaded lazily in `shell.qml` only while enabled & non-empty): switches via `LazyLoader` between **Locked mode** (`LockedWidgetWindow` — tightly sized `WlrLayer.Bottom` `PanelWindow` per widget, click-through `mask: Region {}` unless `interactive`, minimal VRAM & damage) and **Unlocked mode** (`WidgetsEditCanvas` + `DraggableWidgetFrame` + `WidgetToolbar` — smooth native-refresh drag, 10 px magnetic center-alignment snap guides bypassed with `Shift`, and hover scale/reset/lock pill).
- Desktop widget contract (properties injected by the host `Loader`): `widgetData` (object), `screenName` (string), `widgetScale` (real), `editing` (bool).
- IPC (`bar/BarIpc.qml`): `toggleWidgets`, `toggleWidgetsLock`, `resetWidgets`.

### DockService & Bottom App Dock (`dock/`)
- `DockService`: persisted state backed by `ConfigService.options` (`dockMode`: `"off" | "start" | "always"`, `dockApps`: ordered desktop entry ids, `dockIconSize`: `36..64` px). Resolves `entries` against `AppService.apps` in pinned order; `active`, `shownOnScreen(screenName)`, `isPinned(entry)`, `setMode(m)`, `setIconSize(sz)`, `toggleApp(entry)`, `removeEntry(entry)`, `moveEntry(entry, delta)`, `clearApps()`, `launch(entry)`.
- `dock/{DockLayer,DockWindow,DockItem}.qml`: lazily mounted in `shell.qml` only while `DockService.active`; per-screen frosted bottom `WlrLayer.Top` `PanelWindow` (`ExclusionMode.Ignore`, tight pill click mask) with hover lift & app-name tooltip. `DropdownPopup` punches an exact `Intersection.Subtract` click-through cutout over the dock while non-dim popups (`StartMenu`) are open so dock tiles stay clickable directly underneath.
- Editor UI: `menus/start/StartDockPage.qml` (Dock tab right next to Theme in `StartNavBar.qml`) with visibility `TabStrip`, tile size slider, reorderable pinned strip, and searchable installed-app toggle list.

---

## Components
- `IslandContainer` — root of every island. Contract props injected by BarSection:
  `screenName: string`, `barWindow: var`, `shown: bool`. Also `padding spacing square`, default children → RowLayout.
- `PillBadge` — `text icon fill fg square interactive minWidth maxTextWidth fontSize hPadding`, `hovered pressed`, signals `clicked(mouse) scrolled(wheel)`, extra children appended.
- `ThemedIcon` — `name color size pack` (`pack` "" = active pack).
- `DropdownPopup` — root of every menu: a full-screen transparent **overlay layer surface** (`PanelWindow`,
  `ExclusionMode.Ignore`, `WlrKeyboardFocus.Exclusive` while open → text fields + Escape work).
  Set `menuName`, `screenName`, `anchorItem`, `barWindow`. Optional settings:
  - `panelWidth`
  - `topOffset` (gap below the bar, default `Theme.menuGap`)
  - `align`: `Qt.AlignHCenter` (default, under the anchor), `Qt.AlignLeft` (flush with the anchor's island), or `Qt.AlignRight`
  - `centered` (middle of the screen) and `dim` (darkened backdrop)

  Read-only: `menuId`, `isOpen`. Methods: `toggle()`, `open()`, `close()`. Children go into a padded ColumnLayout
  (`spacing: Theme.menuSpacing`, give children `Layout.fillWidth: true`). A click below the bar that misses the
  panel closes it, and so does Escape. `mask` covers only the area below the bar (and nothing while closing), so bar
  buttons stay clickable and switch menus directly. Panel x is clamped to the screen.
  Heavy content can be wrapped in `Loader { active: isOpen }` to load lazily.
  In use: SettingsMenu `align: Qt.AlignLeft`, PowerMenu `align: Qt.AlignRight`, LauncherMenu `centered + dim`.
- Menu names in use: `settings launcher spotify layout volume brightness network bluetooth battery cpu ram gpu calendar power` (also used by `qs ipc call bar toggleMenu <name>`).
- Settings tabs (`menus/settings/`): Size (incl. `FontPicker`: inline searchable list of `Qt.fontFamilies()`),
  Theme, Effects, Icons (previews every name in `Theme.iconNames` per pack), Features, Notify
  (`NotificationsTab`: on/off, `notifPosition notifWidth notifRadius notificationTimeout notifMaxVisible notifShowIcons`,
  test button → `NotificationService.sendTest()`), System. Desktop widget controls live inside `StartMenu`'s Theme tab
  (`menus/start/StartThemePage.qml` + `StartWidgetsSection.qml`), separated from themes by `"Theme"` / `"Widgets"` bars. **Features** switches
  status badges (ids in `statusItems`) and islands (ids in `layoutLeft/Center/Right`) on/off; re-enabling
  restores the default position (badge order = key order of `ModuleRegistry.statusBadges`). A new optional
  badge/island should get a row in `FeaturesTab.qml`.
- `StyledText` (`dim`), `MenuButton` (`text icon trailingText highlighted danger`, `clicked()`),
  `MenuCard` (`pad spacing fill showBorder`), `MenuBanner` (badge-fill top hero banner with circular icon medallion: `icon title subtitle valueText uppercase fill fg customLeading leading trailing`),
  `CircleIconButton` (circular outlined icon button with optional `spinning` animation: `icon active spinning size iconSize`, `clicked()`),
  `ThemedSlider` / `SliderRow` (controlled: `value wheelEnabled`, signals `moved(v) released(v)`; SliderRow adds `label suffix decimals formatter`),
  `ThemedSwitch` / `SwitchRow` (controlled: `checked`, `toggled(bool)`; SwitchRow adds `label description`),
  `SectionHeader` (`text showLine trailing` — inline-hairline uppercase card header), `SectionBar` (`title`), `TabStrip` (`model currentIndex`, `selected(index)`), `FrostSheen` (frosted top sheen when `Theme.frosted`).

## Module contract
```qml
import QtQuick
import "../services"
import "../components"
import "../menus"

IslandContainer {
    id: root
    PillBadge { id: btn; icon: "power"; square: true
        onClicked: menu.toggle() }
    PowerMenu { id: menu; menuName: "power"; screenName: root.screenName
                anchorItem: btn; barWindow: root.barWindow }
}
```
Status badges (`modules/status/*.qml`) have a `PillBadge` root plus the same three contract
properties (`screenName barWindow shown`), and own their menu the same way.

## Icon names (must exist in every pack; keep `Theme.iconNames` in sync)
`settings apps search spotify prev play pause next speaker speaker-low speaker-mute mic mic-mute brightness wifi wifi-low wifi-off ethernet bluetooth bluetooth-off battery-full battery-half battery-low battery-charging cpu ram gpu clipboard keyboard calendar power lock reboot logout suspend chevron-left chevron-right check refresh close bell dashboard dock monitor paintbrush weather-sun weather-moon weather-partly weather-cloud weather-fog weather-rain weather-snow weather-storm`
