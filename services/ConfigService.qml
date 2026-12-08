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

    function resetDefaults() {
        for (const key of Object.keys(Defaults.values))
            adapter[key] = Defaults.clone(Defaults.values[key]);
    }

    // One-time migration: move legacy cpu/ram/gpu badges from statusItems into the
    // dedicated `monitor` island right before `status`.
    function _migrate() {
        const monIds = ["cpu", "ram", "gpu"];
        const curStatus = Array.from(adapter.statusItems ?? []);
        const legacy = curStatus.filter(id => monIds.indexOf(id) >= 0);
        if (legacy.length === 0)
            return;
        adapter.monitorItems = legacy;
        adapter.statusItems = curStatus.filter(id => monIds.indexOf(id) < 0);
        const inAny = [adapter.layoutLeft, adapter.layoutCenter, adapter.layoutRight]
            .some(arr => Array.from(arr ?? []).indexOf("monitor") >= 0);
        if (!inAny) {
            const right = Array.from(adapter.layoutRight ?? []);
            const at = right.indexOf("status");
            if (at >= 0)
                right.splice(at, 0, "monitor");
            else
                right.unshift("monitor");
            adapter.layoutRight = right;
        }
    }

    FileView {
        id: file

        path: Quickshell.shellPath("config.json")
        watchChanges: true
        blockLoading: true          // settings are available before the first frame
        printErrors: false

        onLoaded: {
            root._lastSaved = root.snapshot();
            root._migrate();
        }
        onFileChanged: reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                console.info("[ConfigService] creating", path);
                root._lastSaved = root.snapshot();
                writeAdapter();
            } else {
                console.warn("[ConfigService] failed to load config.json, using defaults (error", error, ")");
            }
        }
        // Debounce: sliders emit many changes per second.
        onAdapterUpdated: saveTimer.restart()

        JsonAdapter {
            id: adapter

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
            property string colorBadgeFill: Defaults.values.colorBadgeFill
            property string colorForeground: Defaults.values.colorForeground
            property string colorAccent: Defaults.values.colorAccent
            property string colorBorder: Defaults.values.colorBorder
            property string colorText: Defaults.values.colorText
            property string colorUrgent: Defaults.values.colorUrgent
            property string colorCapsule: Defaults.values.colorCapsule

            // Blur & transparency
            property real islandOpacity: Defaults.values.islandOpacity
            property real borderOpacity: Defaults.values.borderOpacity
            property int borderWidth: Defaults.values.borderWidth
            property bool compositorBlur: Defaults.values.compositorBlur

            // Animations
            property bool animationsEnabled: Defaults.values.animationsEnabled
            property real animationSpeed: Defaults.values.animationSpeed

            // Icons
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

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: {
            const s = root.snapshot();
            if (s === root._lastSaved)
                return;
            root._lastSaved = s;
            file.writeAdapter();
        }
    }
}
