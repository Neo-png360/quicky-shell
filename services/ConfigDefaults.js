.pragma library

// Single source of truth for persisted setting defaults.

var values = {
    schemaVersion: 8,

    // ── Dimensions ─────────────────────────────────────────────
    uiScale: 1.0,
    barHeight: 34,
    barMargin: 4,
    islandSpacing: 6,
    sliderThickness: 24,
    barItemRadius: 12,
    islandRadius: 11,
    badgeRadius: 12,
    windowPadding: 14,
    tagRoundness: 100,
    fontScale: 1.0,
    fontFamily: "Noto Sans",

    // ── Theme & colors ─────────────────────────────────────────
    themePreset: "Mockup Green",
    colorIslandBg: "#12110E",
    colorCardBg: "#1D1C17",
    colorBadgeFill: "#4A9E62",
    colorForeground: "#14120F",
    colorAccent: "#9ED98A",
    colorBorder: "#38342B",
    colorText: "#EFECE2",
    colorUrgent: "#E85D4A",
    colorCapsule: "#EFECE2",
    customThemes: [],
    syncMangoBorders: true,
    themeWallpaper: "assets/wallpapers/green.png",
    greeterMonitor: "",
    greeterAutoLogin: false,
    greeterDefaultUser: "",
    cursorTheme: "",
    cursorSize: 24,
    middleClickScroll: false,

    // ── Blur & transparency ────────────────────────────────────
    islandOpacity: 0.4,
    windowOpacity: 0.38,
    borderOpacity: 0.12,
    borderWidth: 2,
    compositorBlur: true,

    // ── Animations ─────────────────────────────────────────────
    animationsEnabled: true,
    animationSpeed: 1.0,

    // ── Icons ──────────────────────────────────────────────────
    iconPack: "minimal",

    // ── Bar content ────────────────────────────────────────────
    layoutLeft: ["settings", "tags", "tray"],
    layoutCenter: ["launcher", "window", "spotify"],
    layoutRight: ["monitor", "status", "powerProfile", "notifications"],
    monitorItems: ["cpu", "ram", "gpu"],
    statusItems: ["clipboard", "layout", "volume", "network", "clock"],
    connectIslandItems: false,
    superTabWorkspaceScroll: true,
    statsInterval: 2000,
    terminal: "",
    notificationsEnabled: true,
    notificationTimeout: 6000,
    notifPosition: "top-right",
    notifWidth: 380,
    notifRadius: 14,
    notifMaxVisible: 5,
    notifShowIcons: true,
    tagCount: 9,
    clockFormat: "HH:mm - dd/MM/yyyy",
    dateLanguage: "en",
    windowTitleMaxWidth: 360,
    spotifyHideWhenClosed: true,
    weatherAutoLocation: false,
    weatherLocation: "",
    weatherUnit: "C",

    // ── Desktop widgets ────────────────────────────────────────
    desktopWidgetsEnabled: true,
    desktopWidgetsLocked: false,
    desktopWidgets: [
        { id: "clock-1", type: "clock", screen: "", x: 0.5, y: 0.14, scale: 1.0, enabled: true }
    ],

    // ── Bottom app dock ────────────────────────────────────────
    dockMode: "start",
    dockApps: [],
    dockIconSize: 46,
    keyboardLayouts: [
        { label: "ENG", xkb: "English (US)" },
        { label: "RO", xkb: "Romanian" },
        { label: "RU", xkb: "Russian" }
    ],

    // ── Tablet / 2-in-1 / Touch ────────────────────────────────
    autoRotate: false,
    rotationOutput: "",
    touchEnabled: true,
    touchMouseEmulation: true,
    touchMonitor: "",
    oskAutoShow: true,

    // ── Backends ───────────────────────────────────────────────
    liveAudio: true,
    audioBackend: "auto",
    liveNetwork: true,
    liveLayout: true,
    livePower: true,
    cmdLock: "loginctl lock-session",
    cmdSuspend: "systemctl suspend",
    cmdLogout: "mmsg dispatch quit",
    cmdReboot: "systemctl reboot",
    cmdShutdown: "systemctl poweroff"
};

var colorKeys = [
    "colorIslandBg", "colorCardBg", "colorBadgeFill", "colorForeground", "colorAccent",
    "colorBorder", "colorText", "colorUrgent", "colorCapsule"
];

function clone(v) {
    return JSON.parse(JSON.stringify(v));
}

function toPlain(v) {
    if (v === null || v === undefined || typeof v !== "object")
        return v;
    if (Array.isArray(v) || typeof v.length === "number") {
        var arr = [];
        for (var i = 0; i < v.length; i++)
            arr.push(toPlain(v[i]));
        return arr;
    }
    var obj = {};
    var keys = Object.keys(v).sort();
    for (var j = 0; j < keys.length; j++)
        obj[keys[j]] = toPlain(v[keys[j]]);
    return obj;
}

function snapshot(adapter) {
    var o = {};
    var keys = Object.keys(values);
    for (var i = 0; i < keys.length; i++)
        o[keys[i]] = toPlain(adapter[keys[i]]);
    return JSON.stringify(o);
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
        .some(function(arr) { return toPlain(arr || []).indexOf(id) >= 0; });
}

function _replacePowerIsland(list) {
    var arr = toPlain(list || []);
    var out = [];
    for (var i = 0; i < arr.length; i++) {
        var id = arr[i] === "power" ? "notifications" : arr[i];
        if (out.indexOf(id) < 0)
            out.push(id);
    }
    return out;
}

function migrate(adapter) {
    var ver = Number(adapter.schemaVersion) || 0;

    // 1) Move legacy cpu/ram/gpu badges from statusItems into `monitorItems`.
    var monIds = ["cpu", "ram", "gpu"];
    var curStatus = toPlain(adapter.statusItems || []);
    var legacy = curStatus.filter(function(id) { return monIds.indexOf(id) >= 0; });
    if (legacy.length > 0) {
        var merged = toPlain(adapter.monitorItems || []);
        for (var m = 0; m < legacy.length; m++) {
            if (merged.indexOf(legacy[m]) < 0)
                merged.push(legacy[m]);
        }
        adapter.monitorItems = merged;
        adapter.statusItems = curStatus.filter(function(id) { return monIds.indexOf(id) < 0; });
        if (!hasIsland(adapter, "monitor")) {
            var right = toPlain(adapter.layoutRight || []);
            var at = right.indexOf("status");
            if (at >= 0) right.splice(at, 0, "monitor");
            else right.unshift("monitor");
            adapter.layoutRight = right;
        }
    }

    // 2) v2: Add tray after tags once on upgrade.
    if (ver < 2) {
        if (!hasIsland(adapter, "tray")) {
            var left = toPlain(adapter.layoutLeft || []);
            var tagsAt = left.indexOf("tags");
            if (tagsAt >= 0) left.splice(tagsAt + 1, 0, "tray");
            else left.push("tray");
            adapter.layoutLeft = left;
        }
    }

    // 3) v3: Move tray out of layoutRight/layoutCenter into layoutLeft right after tags.
    if (ver < 3) {
        if (hasIsland(adapter, "tray")) {
            adapter.layoutCenter = toPlain(adapter.layoutCenter || []).filter(function(x) { return x !== "tray"; });
            adapter.layoutRight = toPlain(adapter.layoutRight || []).filter(function(x) { return x !== "tray"; });
            var l = toPlain(adapter.layoutLeft || []).filter(function(x) { return x !== "tray"; });
            var tAt = l.indexOf("tags");
            if (tAt >= 0) l.splice(tAt + 1, 0, "tray");
            else l.push("tray");
            adapter.layoutLeft = l;
        }
    }

    // 4) v5: Self-heal empty desktopWidgets list caused by earlier QVariantList Array.isArray check.
    if (ver < 5) {
        var curW = toPlain(adapter.desktopWidgets || []);
        if (!Array.isArray(curW) || curW.length === 0)
            adapter.desktopWidgets = clone(values.desktopWidgets);
    }

    // 5) v6: Replace power island with notifications, rescale windowOpacity (0% = old 60%), enable liveNetwork.
    if (ver < 6) {
        adapter.layoutLeft = _replacePowerIsland(adapter.layoutLeft);
        adapter.layoutCenter = _replacePowerIsland(adapter.layoutCenter);
        adapter.layoutRight = _replacePowerIsland(adapter.layoutRight);
        var oldWinOp = Number(adapter.windowOpacity);
        if (isFinite(oldWinOp))
            adapter.windowOpacity = Math.round(Math.max(0, Math.min(1, (oldWinOp - 0.6) / 0.4)) * 100) / 100;
        adapter.liveNetwork = true;
    } else if (hasIsland(adapter, "power")) {
        adapter.layoutLeft = _replacePowerIsland(adapter.layoutLeft);
        adapter.layoutCenter = _replacePowerIsland(adapter.layoutCenter);
        adapter.layoutRight = _replacePowerIsland(adapter.layoutRight);
    }

    // 6) v7: Single-file user settings (~/.config/quicky/config.json) including customThemes array.
    if (ver < 7) {
        var curCustom = toPlain(adapter.customThemes || []);
        adapter.customThemes = Array.isArray(curCustom) ? curCustom : [];
    }

    // 7) v8: Add powerProfile island before notifications once on upgrade (auto-hides without PPD/TLP).
    if (ver < 8) {
        if (!hasIsland(adapter, "powerProfile")) {
            var r = toPlain(adapter.layoutRight || []);
            var nAt = r.indexOf("notifications");
            if (nAt >= 0) r.splice(nAt, 0, "powerProfile");
            else r.push("powerProfile");
            adapter.layoutRight = r;
        }
        adapter.schemaVersion = values.schemaVersion;
    }

    if (adapter.themeWallpaper === "assets/wallpapers/pink.png")
        adapter.themeWallpaper = "assets/wallpapers/cupcake.png";
}

function resolveConfigPath(envConfig, xdgConfigHome, home, fallbackShellConfig) {
    var explicit = String(envConfig ?? "").trim();
    if (explicit !== "")
        return explicit;
    var xdg = String(xdgConfigHome ?? "").trim().replace(/\/+$/, "");
    if (xdg !== "")
        return xdg + "/quicky/config.json";
    var h = String(home ?? "").trim().replace(/\/+$/, "");
    if (h !== "")
        return h + "/.config/quicky/config.json";
    return String(fallbackShellConfig ?? "");
}

function portablePath(rawPath, home) {
    var s = String(rawPath ?? "").trim();
    var h = String(home ?? "").trim().replace(/\/+$/, "");
    if (h !== "" && s.indexOf(h + "/") === 0)
        return "~/" + s.slice(h.length + 1);
    return s;
}
