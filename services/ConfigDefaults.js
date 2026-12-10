.pragma library

// Single source of truth for every persisted setting's DEFAULT value.
// Adding a setting = add it here + declare a typed property in ConfigService's JsonAdapter.
// ConfigService.resetDefaults() copies every key below back into the adapter.

var maxTags = 9;                  // hard cap on workspace tags shown in the bar

var values = {
    schemaVersion: 4,             // one-time layout migrations

    // ── Dimensions ─────────────────────────────────────────────
    barHeight: 34,            // 30..42 px, island height
    barMargin: 4,             // 0..18 px, gap between islands and the screen edges
    islandSpacing: 6,         // transparent gap between islands
    sliderThickness: 24,      // 6..24 px, slider pill track height (24 = matches ball height)
    islandRadius: 11,
    badgeRadius: 12,
    tagRoundness: 100,        // workspace tag corners, 0 = square .. 100 = fully round
    fontScale: 1.0,
    fontFamily: "Noto Sans",

    // ── Theme & colors (hex strings) ───────────────────────────
    themePreset: "Nord Frost",
    colorIslandBg: "#2E3440",
    colorCardBg: "#3B4252",       // inner widget cards inside floating menus
    colorBadgeFill: "#88C0D0",
    colorForeground: "#2E3440",   // text/icons drawn ON badges
    colorAccent: "#ECEFF4",       // active tag / highlights
    colorBorder: "#4C566A",
    colorText: "#ECEFF4",         // text/icons drawn on islands & menus
    colorUrgent: "#BF616A",
    colorCapsule: "#E5E9F0",      // Spotify play/pause capsule
    syncMangoBorders: true,       // sync MangoWM window border colors via scripts/sync-mango-theme.sh
    themeWallpaper: "",           // last wallpaper applied from Start Menu Theme tab (restored via swaybg)
    greeterMonitor: "",           // preferred monitor output name for Quicky Login Manager ("" = auto)

    // ── Blur & transparency ────────────────────────────────────
    islandOpacity: 0.4,           // 0.2..1.0
    windowOpacity: 0.75,          // 0.2..1.0, menus / OSD / notifications
    borderOpacity: 0.12,
    borderWidth: 2,
    compositorBlur: true,         // frosted blur on all shell windows

    // ── Animations ─────────────────────────────────────────────
    animationsEnabled: true,
    animationSpeed: 1.0,          // duration multiplier: 0 = instant, 2 = slow/smooth

    // ── Icons ──────────────────────────────────────────────────
    iconPack: "minimal",          // folder name under assets/icons/

    // ── Bar content (ids from ModuleRegistry) ──────────────────
    layoutLeft: ["settings", "tags", "tray"],
    layoutCenter: ["launcher", "window", "spotify"],
    layoutRight: ["monitor", "status", "power"],
    monitorItems: ["cpu", "ram", "gpu"],
    // Laptop features (brightness, battery) are off by default on desktop PCs;
    // install.sh enables them automatically on laptops and FeaturesTab toggles them anytime.
    statusItems: ["clipboard", "layout", "volume", "network", "bluetooth", "clock"],
    statsInterval: 2000,          // ms between CPU/RAM/GPU samples (1000..10000)
    terminal: "",                 // launcher: terminal for Terminal=true apps ("" = auto-detect $TERMINAL or any installed terminal)
    notificationsEnabled: true,   // own the DBus notification daemon (turn off for mako/dunst/noctalia)
    notificationTimeout: 6000,    // ms a popup stays when the app gives no timeout
    notifPosition: "top-right",   // top-left | top-center | top-right | bottom-left | bottom-right
    notifWidth: 380,              // px (scaled by fontScale)
    notifRadius: 14,              // card corner radius (own value: never pill-shaped)
    notifMaxVisible: 5,           // popups shown at once
    notifShowIcons: true,         // app icon / image on the card
    tagCount: 9,                  // 1..9; tags above MangoWM's tag_num are disabled
    clockFormat: "HH:mm - dd/MM/yyyy",
    windowPlaceholder: "",
    windowTitleMaxWidth: 360,
    spotifyHideWhenClosed: true,
    weatherAutoLocation: false,   // opt-in IP geolocation (asked during install.sh or Settings -> System)
    weatherLocation: "",          // manual location: City or /Continent/Country/City
    weatherUnit: "C",             // "C" | "F"

    // ── Desktop widgets (background layer, draggable when unlocked) ──
    desktopWidgetsEnabled: true,
    desktopWidgetsLocked: false,  // false = hover to drag/resize; true = click-through minimal-RAM mode
    desktopWidgets: [
        { id: "clock-1", type: "clock", screen: "", x: 0.5, y: 0.14, scale: 1.0, enabled: true }
    ],
    // label shown in the bar  <->  XKB layout name reported by MangoWM.
    // Order must match `xkb_rules_layout` in your mango config
    // (entry i, 0-based -> `mmsg dispatch switch_keyboard_layout,<i+1>`; mango 0.19.9 counts from 1,
    //  0 means "cycle" — verified in mango's source, its online docs are wrong here).
    keyboardLayouts: [
        { label: "ENG", xkb: "English (US)" },
        { label: "RO", xkb: "Romanian" },
        { label: "RU", xkb: "Russian" }
    ],

    // ── Backends: true = run real commands, false = inert placeholder ──
    liveAudio: true,
    audioBackend: "auto",         // "auto" | "pipewire" (wpctl) | "pulseaudio" (pactl)
    liveNetwork: false,           // nmcli Wi-Fi control (Ethernet still detected via sysfs)
    liveLayout: true,             // mmsg dispatch switch_keyboard_layout
    livePower: true,              // commands below
    cmdLock: "loginctl lock-session",
    cmdSuspend: "systemctl suspend",
    cmdLogout: "mmsg dispatch quit",
    cmdReboot: "systemctl reboot",
    cmdShutdown: "systemctl poweroff"
};

// Keys that hold colors (used by the settings color editor and presets).
var colorKeys = [
    "colorIslandBg", "colorCardBg", "colorBadgeFill", "colorForeground", "colorAccent",
    "colorBorder", "colorText", "colorUrgent", "colorCapsule"
];

function clone(v) {
    return JSON.parse(JSON.stringify(v));
}

function defaultStatusItems(hasBrightness, hasBattery) {
    var out = values.statusItems.slice();
    if (hasBrightness && out.indexOf("brightness") < 0)
        out.splice(Math.max(0, out.indexOf("network")), 0, "brightness");
    if (hasBattery && out.indexOf("battery") < 0)
        out.splice(Math.max(0, out.indexOf("clock")), 0, "battery");
    return out;
}

function hasIsland(adapter, id) {
    return [adapter.layoutLeft, adapter.layoutCenter, adapter.layoutRight]
        .some(function(arr) { return Array.from(arr || []).indexOf(id) >= 0; });
}

// One-time safe upgrades for existing config.json files.
function migrate(adapter) {
    // 1) Move legacy cpu/ram/gpu badges from statusItems into the dedicated `monitor` island.
    var monIds = ["cpu", "ram", "gpu"];
    var curStatus = Array.from(adapter.statusItems || []);
    var legacy = curStatus.filter(function(id) { return monIds.indexOf(id) >= 0; });
    if (legacy.length > 0) {
        adapter.monitorItems = legacy;
        adapter.statusItems = curStatus.filter(function(id) { return monIds.indexOf(id) < 0; });
        if (!hasIsland(adapter, "monitor")) {
            var right = Array.from(adapter.layoutRight || []);
            var at = right.indexOf("status");
            if (at >= 0) right.splice(at, 0, "monitor");
            else right.unshift("monitor");
            adapter.layoutRight = right;
        }
    }

    // 2) v2: Add tray after tags once on upgrade.
    if ((Number(adapter.schemaVersion) || 0) < 2) {
        if (!hasIsland(adapter, "tray")) {
            var left = Array.from(adapter.layoutLeft || []);
            var tagsAt = left.indexOf("tags");
            if (tagsAt >= 0) left.splice(tagsAt + 1, 0, "tray");
            else left.push("tray");
            adapter.layoutLeft = left;
        }
    }

    // 3) v3: Move tray out of layoutRight/layoutCenter into layoutLeft right after tags.
    if ((Number(adapter.schemaVersion) || 0) < 3) {
        if (hasIsland(adapter, "tray")) {
            adapter.layoutCenter = Array.from(adapter.layoutCenter || []).filter(function(x) { return x !== "tray"; });
            adapter.layoutRight = Array.from(adapter.layoutRight || []).filter(function(x) { return x !== "tray"; });
            var l = Array.from(adapter.layoutLeft || []).filter(function(x) { return x !== "tray"; });
            var tAt = l.indexOf("tags");
            if (tAt >= 0) l.splice(tAt + 1, 0, "tray");
            else l.push("tray");
            adapter.layoutLeft = l;
        }
        adapter.schemaVersion = 3;
    }

    if (adapter.themeWallpaper === "assets/wallpapers/pink.png")
        adapter.themeWallpaper = "assets/wallpapers/cupcake.png";
}
