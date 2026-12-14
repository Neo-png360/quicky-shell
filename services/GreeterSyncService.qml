pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keeps /var/lib/quicky-greeter/{theme.json,wallpaper.img} synced with Quicky's active theme.
Singleton {
    id: root

    readonly property var o: ConfigService.options
    readonly property bool syncing: syncProc.running
    readonly property int syncCount: _syncCount
    readonly property string _scriptPath: Quickshell.shellPath("scripts/sync-greeter-theme.sh")
    readonly property string _stateDir: Quickshell.env("QUICKY_GREETER_STATE") || "/var/lib/quicky-greeter"
    readonly property string _resolvedWall: {
        const raw = String(o.themeWallpaper ?? "").trim();
        if (raw !== "")
            return ThemePresets.resolveWallpaperPath(raw === "assets/wallpapers/pink.png" ? "assets/wallpapers/cupcake.png" : raw);
        return ThemePresets.wallpaperPath(o.themePreset);
    }
    readonly property string syncKey: [
        o.themePreset, o.colorIslandBg, o.colorCardBg, o.colorBadgeFill,
        o.colorAccent, o.colorBorder, o.colorText, o.colorUrgent,
        o.fontFamily, o.fontScale, o.islandRadius, o.badgeRadius,
        o.borderWidth, o.borderOpacity, o.windowOpacity, o.iconPack,
        o.greeterMonitor, root._resolvedWall
    ].join("|")

    property bool _ready: false
    property bool _installed: false
    property string _lastSynced: ""
    property string _syncingKey: ""
    property bool _rerun: false
    property int _syncCount: 0

    Component.onCompleted: {
        root._ready = true;
        probeProc.running = true;
    }

    onSyncKeyChanged: if (root._ready && root._installed) debounce.restart()

    function syncNow() {
        debounce.stop();
        root._lastSynced = "";
        root._sync(true);
    }

    function _payload() {
        return JSON.stringify({
            themePreset: o.themePreset,
            colorIslandBg: o.colorIslandBg,
            colorCardBg: o.colorCardBg,
            colorBadgeFill: o.colorBadgeFill,
            colorAccent: o.colorAccent,
            colorBorder: o.colorBorder,
            colorText: o.colorText,
            colorUrgent: o.colorUrgent,
            fontFamily: o.fontFamily,
            fontScale: o.fontScale,
            islandRadius: o.islandRadius,
            badgeRadius: o.badgeRadius,
            borderWidth: o.borderWidth,
            borderOpacity: o.borderOpacity,
            windowOpacity: o.windowOpacity,
            iconPack: o.iconPack,
            loginMonitor: String(o.greeterMonitor ?? "").trim(),
            defaultUser: Quickshell.env("USER") || ""
        }, null, 2);
    }

    function _sync(force) {
        if (!force && !root._installed) return;
        if (syncProc.running) { root._rerun = true; return; }
        const key = root.syncKey;
        if (!force && key === root._lastSynced) return;
        root._syncingKey = key;
        syncProc.command = ["bash", root._scriptPath, "--strict", root._payload(), root._resolvedWall];
        syncProc.running = true;
    }

    Process {
        id: probeProc
        command: ["sh", "-c", "[ -d \"$1\" ] && [ -w \"$1\" ]", "_", root._stateDir]
        onExited: exitCode => {
            root._installed = (exitCode === 0);
            if (root._installed && root._ready) debounce.restart();
        }
    }

    Timer { id: debounce; interval: 400; onTriggered: root._sync(false) }

    Process {
        id: syncProc
        onExited: exitCode => {
            const doneKey = root._syncingKey;
            root._syncingKey = "";
            syncProc.command = [];
            if (exitCode === 0) {
                root._installed = true;
                root._lastSynced = doneKey;
                root._syncCount += 1;
            } else if (exitCode === 2) {
                root._installed = false;
            }
            if (root._rerun) {
                root._rerun = false;
                if (root._installed) debounce.restart();
            }
        }
    }
}
