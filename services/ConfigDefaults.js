.pragma library

// Single source of truth for every persisted setting's DEFAULT value.
// Adding a setting = add it here + declare a typed property in ConfigService's JsonAdapter.
// ConfigService.resetDefaults() copies every key below back into the adapter.

var maxTags = 9;                  // hard cap on workspace tags shown in the bar

var values = {
    // ── Dimensions ─────────────────────────────────────────────
    barHeight: 34,            // 30..80 px, island height
    barMargin: 4,             // gap between islands and the screen edges
    islandSpacing: 6,         // transparent gap between islands
    islandRadius: 11,
    badgeRadius: 12,
    tagRoundness: 100,        // workspace tag corners, 0 = square .. 100 = fully round
    fontScale: 1.0,
    fontFamily: "Noto Sans",

    // ── Theme & colors (hex strings) ───────────────────────────
    themePreset: "Nord Frost",
    colorIslandBg: "#2E3440",
    colorBadgeFill: "#88C0D0",
    colorForeground: "#2E3440",   // text/icons drawn ON badges
    colorAccent: "#ECEFF4",       // active tag / highlights
    colorBorder: "#4C566A",
    colorText: "#ECEFF4",         // text/icons drawn on islands & menus
    colorUrgent: "#BF616A",
    colorCapsule: "#E5E9F0",      // Spotify play/pause capsule

    // ── Blur & transparency ────────────────────────────────────
    islandOpacity: 0.4,           // 0.2..1.0
    borderOpacity: 0.12,
    borderWidth: 2,
    menuShadow: 0,                // drop shadow under menus, 0 (off) .. 100 % (disabled when Mango blur_layer is on)
    compositorBlur: true,         // frosted tint in QML
    blurViaMango: true,           // also run `mmsg dispatch setoption,blur_layer,1`

    // ── Animations ─────────────────────────────────────────────
    animationsEnabled: false,
    animationSpeed: 1.0,          // duration multiplier: 0 = instant, 2 = slow/smooth

    // ── Icons ──────────────────────────────────────────────────
    iconPack: "minimal",          // folder name under assets/icons/

    // ── Bar content (ids from ModuleRegistry) ──────────────────
    layoutLeft: ["settings", "tags"],
    layoutCenter: ["launcher", "window", "spotify"],
    layoutRight: ["status", "power"],
    statusItems: ["cpu", "ram", "gpu", "layout", "volume", "brightness", "network", "bluetooth", "battery", "clock"],
    statsInterval: 2000,          // ms between CPU/RAM/GPU samples (1000..10000)
    terminal: "alacritty",        // launcher: runs Terminal=true apps as `<terminal> -e <cmd>`
    notificationsEnabled: true,   // own the DBus notification daemon (turn off for mako/dunst/noctalia)
    notificationTimeout: 6000,    // ms a popup stays when the app gives no timeout
    notifPosition: "top-right",   // top-left | top-center | top-right | bottom-left | bottom-right
    notifWidth: 380,              // px (scaled by fontScale)
    notifRadius: 14,              // card corner radius (own value: never pill-shaped)
    notifMaxVisible: 5,           // popups shown at once
    notifShowIcons: true,         // app icon / image on the card
    tagCount: 9,                  // 1..9; tags above MangoWM's tag_num are disabled
    clockFormat: "HH:mm - dd/MM/yyyy",
    windowPlaceholder: "WINDOW NAME",
    windowTitleMaxWidth: 360,
    spotifyHideWhenClosed: true,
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
    liveNetwork: true,            // nmcli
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
    "colorIslandBg", "colorBadgeFill", "colorForeground", "colorAccent",
    "colorBorder", "colorText", "colorUrgent", "colorCapsule"
];

function clone(v) {
    return JSON.parse(JSON.stringify(v));
}
