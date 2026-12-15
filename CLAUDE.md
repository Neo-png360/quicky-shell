# #quicky (Quickshell for MangoWM) — Engineering Rules

Read `ARCHITECTURE.md` before any change: it holds the public API contract of every
service, component and module. Keep it in sync when you change an API.
Also read and update `CHANGELOG.md` on every change so other contributors and AI assistants know what changed and whether it was verified.

## Core Architecture
- **Strict Separation of Concerns:**
  - `services/` contains ONLY `pragma Singleton` QML files managing state, `Process` IPC, `Mpris`, and `FileView` persistence. Never place visual `Item`, `Rectangle`, or layout code inside `services/`. Non-visual helper types and command/parser libraries used by one singleton go in `services/<name>/` (e.g. `services/audio/{AudioChannel.qml,AudioStreams.qml,AudioCommands.js}` and `services/network/{WiredStatus.qml,NetworkCommands.js}`) and that folder is imported in `shell.qml`; shared JS libraries (`.pragma library`) may sit in `services/`.
  - `modules/` contains ONLY top-bar island components (and `modules/status/` badges hosted by `SystemStatusGroup` / `MonitorGroup`). Modules read state from `services/` and open menus from `menus/`. Never run shell commands (`Process`) inside `modules/` or `menus/`.
  - `menus/` contains ONLY pull-down popup panels whose root is `components/DropdownPopup.qml` (large menus split into `menus/<name>/` sub-files).
  - `components/` contains ONLY generic, theme-aware UI primitives.
  - `dock/` holds the bottom app dock windows (`DockLayer`, `DockWindow`, `DockItem`), `widgets/` holds draggable desktop widgets (`WlrLayer.Bottom`), `osd/` holds click-through overlay layer windows (`PanelWindow`, `mask: Region {}`, `ExclusionMode.Ignore`), `notifications/` holds the notification popup window and cards, `greeter/` holds the standalone `greetd` login shell (with its own `greeter/qmldir`), `themes/` holds JSON theme presets, and `scripts/` holds CLI/helper shell scripts.
- **No Legacy Root Imports:** Never use `import "root:/..."` (breaks QML LSP and singletons). Always use relative imports (`import "../services"`, `import "../components"`, `import "../menus"`) and `qmldir` singletons.
- **File Size Limit:** Keep every `.qml` file under 200 lines. If a component or settings tab grows larger, split it into subcomponents.
- **Theme tokens only:** Never hardcode colors, radii, font sizes or durations in modules/menus. Read them from the `Theme` singleton (derived from `ConfigService`). New tokens go into `ConfigService` (persisted) + `Theme` (derived).
- **Every new persisted setting** = its default in `services/ConfigDefaults.js` + one typed property in the `JsonAdapter` of `services/ConfigService.qml` (initialised from `Defaults.values.<key>`). Never mutate arrays/objects in place; assign new values via `ConfigService.set()`.
- **`services/qmldir` is hand-written** (it disables Quickshell's auto-generated qmldir for that folder): every new singleton MUST be listed there. `bar/` holds the per-screen window (`Bar.qml`), `BarSection.qml` and `BarIpc.qml` (`quicky ipc call bar …`).

## Layout & Compositor Rules
- **Floating Islands:** The main `PanelWindow` MUST have `color: "transparent"`. Only individual islands (`IslandContainer.qml`) draw backgrounds, creating transparent gaps between modules.
- **Non-Intrusive Dropdowns:** Never resize the main bar's `PanelWindow` height or `exclusiveZone` when opening a dropdown menu. All pull-down menus MUST render inside their own window, `DropdownPopup.qml`, so MangoWM tiled windows never shift. That window is a full-screen transparent OVERLAY layer surface with `ExclusionMode.Ignore`, NOT an xdg_popup: popups of the bar never got keyboard focus (text fields were dead) and grabbing popups froze input. It takes `WlrKeyboardFocus.Exclusive` only while open. Its mask covers only the area below the bar, so bar buttons stay clickable. Placement is set with `align` (left/center/right under the anchor) or `centered`.
- **One menu at a time:** Menus open/close only through `PopupService` (`toggle(id)` / `close()`); never set a popup's visibility directly from a module.
- **Multi-Monitor Isolation:** Instantiate one bar per screen via `Variants { model: Quickshell.screens }`. Pass `screen.name` to `TagBar` and `ActiveWindow` so each monitor displays its own MangoWM tags and focused client.
- **Backends:** `AudioService`, `NetworkService`, `LayoutService` and `PowerService` run real commands when their `live*` flag is `true` (all four default to `true`) and fall back to inert local state when off or the tool is missing — never crash or spam on missing CLI tools. Never show fake data (e.g. invented Wi-Fi networks); show an empty/“off” state instead.
- **Dependencies:** every external program the bar runs or needs (CLI tool, daemon, font, Qt module) MUST be listed in `install.sh` (`DEPS` array: req/opt, command, package, purpose) and in README "Requirements". Add it in the same change that starts using it.
- **Never swap system daemons in the installer:** `install.sh` must not install TLP, and must not stop or remove `power-profiles-daemon` (or any other system service the user already runs). Replacing PPD with TLP on 2026-12-10 caused hard reboots on an NVIDIA hybrid laptop. Install missing packages only; never `pacman -R` anything.
- **Workspace tags:** at most 9 (`MangoService.tagsForMonitor` clamps, settings slider is 1–9).

## Directory registration (learned on first run)
- Quickshell only registers types for directories reachable via `import` from `shell.qml`. Islands/badges are loaded dynamically by URL, so EVERY UI directory is imported in `shell.qml`. A new directory must be added there, or its files fail with "X is not a type".

## Extending the bar
- **New island:** create `modules/MyThing.qml` following the module contract in `ARCHITECTURE.md`, register it in `services/ModuleRegistry.qml`, then add its id to `layoutLeft` / `layoutCenter` / `layoutRight` in `config.json` (or the defaults in `ConfigService`).
- **New status badge:** create `modules/status/MyBadge.qml`, register it in `ModuleRegistry.statusBadges`, add its id to `statusItems`.
- **New menu:** create `menus/MyMenu.qml` with `DropdownPopup` as root; instantiate it inside the module that opens it.
- **New icon:** add `<name>.svg` to EVERY pack in `assets/icons/*/` (pure white `#FFFFFF` strokes/fills, 24×24 viewBox) — `ThemedIcon` recolors it.

## Quickshell facts (v0.3.x)
- No `--check` flag exists. Run with `qs -p <dir>`; errors appear in `qs log -f` (hot reload on save).
- Quickshell >= 0.3.0 is required. `Quickshell.shellPath()` returns a plain path (use `Qt.resolvedUrl` for image sources).
- MPRIS `position`/`length` are seconds; `position` needs a periodic `positionChanged()` while playing.
- MangoWM IPC: `mmsg watch all-monitors` = one compact JSON line per update (full snapshot, often repeated).

## Testing policy
- Do not launch `quickshell`/`qs` or run compositor commands (`mmsg`) to test unless the user explicitly asks for it in the current session.
