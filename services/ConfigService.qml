pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ConfigDefaults.js" as Defaults

// Persistent user settings in <shell dir>/config.json (FileView + JsonAdapter).
// Defaults live in ConfigDefaults.js; declare each key below with its type.
Singleton {
    id: root

    readonly property alias options: adapter
    readonly property var colorKeys: Defaults.colorKeys
    property string _lastSaved: ""

    // Serialized view of every known key; used to skip redundant writes and to break
    // write -> fileChanged -> reload -> adapterUpdated -> write cycles.
    function snapshot() {
        const o = {};
        for (const key of Object.keys(Defaults.values))
            o[key] = adapter[key];
        return JSON.stringify(o);
    }

    // Write one setting. Arrays/objects must be passed as NEW values (reassign, don't mutate).
    function set(key, value) {
        if (!(key in Defaults.values)) {
            console.warn("[ConfigService] unknown setting:", key);
            return;
        }
        adapter[key] = value;
    }

    function setColor(key, hex) {
        const h = String(hex).trim();
        if (colorKeys.indexOf(key) < 0 || !/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(h))
            return false;
        adapter[key] = h.toUpperCase();
        adapter.themePreset = "Custom";
        return true;
    }

    function applyPreset(name) {
        const p = ThemePresets.get(name);
        if (!p)
            return;
        for (const key of colorKeys) {
            if (p[key] !== undefined)
                adapter[key] = p[key];
        }
        adapter.themePreset = name;
    }

    function hasIsland(id) {
        return (adapter.layoutLeft ?? []).indexOf(id) >= 0
            || (adapter.layoutCenter ?? []).indexOf(id) >= 0
            || (adapter.layoutRight ?? []).indexOf(id) >= 0;
    }
    readonly property bool hasStatusIsland: hasIsland("status")

    // True when the status island is on the bar and contains badge `id` (gates background polling).
    function statusBadgeShown(id) {
        return root.hasStatusIsland && (adapter.statusItems ?? []).indexOf(id) >= 0;
    }

    function resetDefaults() {
        for (const key of Object.keys(Defaults.values))
            adapter[key] = Defaults.clone(Defaults.values[key]);
        adapter.statusItems = Defaults.defaultStatusItems(BrightnessService.available, BatteryService.available);
    }

    FileView {
        id: file
        path: Quickshell.shellPath("config.json")
        watchChanges: true
        blockLoading: true          // settings are available before the first frame
        printErrors: false
        onLoaded: {
            root._lastSaved = root.snapshot();
            Defaults.migrate(adapter);
            if (root.snapshot() !== root._lastSaved) saveTimer.restart();
        }
        onFileChanged: reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                console.info("[ConfigService] creating", path);
                adapter.schemaVersion = Defaults.values.schemaVersion;
                root._lastSaved = root.snapshot();
                writeAdapter();
            } else {
                console.warn("[ConfigService] failed to load config.json, using defaults (error", error, ")");
            }
        }
        onAdapterUpdated: saveTimer.restart()   // debounce rapid slider updates

        JsonAdapter {
            id: adapter

            // 0 when missing from older config.json so Defaults.migrate() runs once on upgrade.
            property int schemaVersion: 0

            // Dimensions
            property int barHeight: Defaults.values.barHeight
            property int barMargin: Defaults.values.barMargin
            property int islandSpacing: Defaults.values.islandSpacing
            property int sliderThickness: Defaults.values.sliderThickness
            property int islandRadius: Defaults.values.islandRadius
            property int badgeRadius: Defaults.values.badgeRadius
            property int tagRoundness: Defaults.values.tagRoundness
            property real fontScale: Defaults.values.fontScale
            property string fontFamily: Defaults.values.fontFamily

            // Theme & colors
            property string themePreset: Defaults.values.themePreset
            property string colorIslandBg: Defaults.values.colorIslandBg
            property string colorCardBg: Defaults.values.colorCardBg
            property string colorBadgeFill: Defaults.values.colorBadgeFill
            property string colorForeground: Defaults.values.colorForeground
            property string colorAccent: Defaults.values.colorAccent
            property string colorBorder: Defaults.values.colorBorder
            property string colorText: Defaults.values.colorText
            property string colorUrgent: Defaults.values.colorUrgent
            property string colorCapsule: Defaults.values.colorCapsule
            property bool syncMangoBorders: Defaults.values.syncMangoBorders
            property string themeWallpaper: Defaults.values.themeWallpaper
            property string greeterMonitor: Defaults.values.greeterMonitor
            // Blur & transparency
            property real islandOpacity: Defaults.values.islandOpacity
            property real windowOpacity: Defaults.values.windowOpacity
            property real borderOpacity: Defaults.values.borderOpacity
            property int borderWidth: Defaults.values.borderWidth
            property bool compositorBlur: Defaults.values.compositorBlur
            // Animations & icons
            property bool animationsEnabled: Defaults.values.animationsEnabled
            property real animationSpeed: Defaults.values.animationSpeed
            property string iconPack: Defaults.values.iconPack

            // Bar content
            property var layoutLeft: Defaults.clone(Defaults.values.layoutLeft)
            property var layoutCenter: Defaults.clone(Defaults.values.layoutCenter)
            property var layoutRight: Defaults.clone(Defaults.values.layoutRight)
            property var monitorItems: Defaults.clone(Defaults.values.monitorItems)
            property var statusItems: Defaults.clone(Defaults.values.statusItems)
            property int statsInterval: Defaults.values.statsInterval
            property string terminal: Defaults.values.terminal
            property bool notificationsEnabled: Defaults.values.notificationsEnabled
            property int notificationTimeout: Defaults.values.notificationTimeout
            property string notifPosition: Defaults.values.notifPosition
            property int notifWidth: Defaults.values.notifWidth
            property int notifRadius: Defaults.values.notifRadius
            property int notifMaxVisible: Defaults.values.notifMaxVisible
            property bool notifShowIcons: Defaults.values.notifShowIcons
            property int tagCount: Defaults.values.tagCount
            property string clockFormat: Defaults.values.clockFormat
            property string windowPlaceholder: Defaults.values.windowPlaceholder
            property int windowTitleMaxWidth: Defaults.values.windowTitleMaxWidth
            property bool spotifyHideWhenClosed: Defaults.values.spotifyHideWhenClosed
            property bool weatherAutoLocation: Defaults.values.weatherAutoLocation
            property string weatherLocation: Defaults.values.weatherLocation
            property string weatherUnit: Defaults.values.weatherUnit
            property bool desktopWidgetsEnabled: Defaults.values.desktopWidgetsEnabled
            property bool desktopWidgetsLocked: Defaults.values.desktopWidgetsLocked
            property var desktopWidgets: Defaults.clone(Defaults.values.desktopWidgets)
            property var keyboardLayouts: Defaults.clone(Defaults.values.keyboardLayouts)
            // Backends
            property bool liveAudio: Defaults.values.liveAudio
            property string audioBackend: Defaults.values.audioBackend
            property bool liveNetwork: Defaults.values.liveNetwork
            property bool liveLayout: Defaults.values.liveLayout
            property bool livePower: Defaults.values.livePower
            property string cmdLock: Defaults.values.cmdLock
            property string cmdSuspend: Defaults.values.cmdSuspend
            property string cmdLogout: Defaults.values.cmdLogout
            property string cmdReboot: Defaults.values.cmdReboot
            property string cmdShutdown: Defaults.values.cmdShutdown
        }
    }

    function saveNow() {
        saveTimer.stop();
        const s = root.snapshot();
        if (s === root._lastSaved)
            return;
        root._lastSaved = s;
        file.writeAdapter();
    }

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: root.saveNow()
    }
}
