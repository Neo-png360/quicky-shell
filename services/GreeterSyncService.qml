pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Automatically keeps /var/lib/quicky-greeter/{theme.json,wallpaper.img}
// in sync with Quicky's active theme, wallpaper, and preferred login monitor.
Singleton {
    id: root

    readonly property var o: ConfigService.options
    readonly property bool syncing: syncProc.running
    readonly property int syncCount: _syncCount
    readonly property string _scriptPath: Quickshell.shellPath("scripts/sync-greeter-theme.sh")
    readonly property string _resolvedWall: {
        const raw = String(o.themeWallpaper ?? "").trim();
        if (raw !== "")
            return ThemePresets.resolveWallpaperPath(raw === "assets/wallpapers/pink.png" ? "assets/wallpapers/cupcake.png" : raw);
        return ThemePresets.wallpaperPath(o.themePreset);
    }
    readonly property string syncKey: [
        o.themePreset, o.colorIslandBg, o.colorCardBg, o.colorBadgeFill,
        o.colorForeground, o.colorAccent, o.colorBorder, o.colorText, o.colorUrgent,
        o.fontFamily, o.fontScale, o.islandRadius, o.badgeRadius,
        o.borderWidth, o.borderOpacity, o.windowOpacity, o.iconPack,
        o.greeterMonitor, root._resolvedWall
    ].join("|")

    property bool _ready: false
    property bool _installed: false
    property string _lastSynced: ""
    property bool _rerun: false
    property int _syncCount: 0
    readonly property string _stateFile: (Quickshell.env("QUICKY_GREETER_STATE") || "/var/lib/quicky-greeter") + "/theme.json"

    Component.onCompleted: {
        root._ready = true;
        if (root._installed)
            debounce.restart();
    }

    onSyncKeyChanged: if (root._ready && root._installed) debounce.restart()

    function syncNow() {
        debounce.stop();
        root._installed = true;
        root._lastSynced = "";
        root._sync();
    }

    function _payload() {
        return JSON.stringify({
            themePreset: o.themePreset,
            colorIslandBg: o.colorIslandBg,
            colorCardBg: o.colorCardBg,
            colorBadgeFill: o.colorBadgeFill,
            colorForeground: o.colorForeground,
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

    function _sync() {
        if (!root._installed)
            return;
        if (syncProc.running) {
            root._rerun = true;
            return;
        }
        const key = root.syncKey;
        if (key === root._lastSynced)
            return;
        root._lastSynced = key;
        syncProc.command = ["bash", root._scriptPath, root._payload(), root._resolvedWall];
        syncProc.running = true;
    }

    // In-process probe: avoids spawning bash at startup or on every slider edit when greetd isn't installed.
    FileView {
        id: probeFile
        path: root._stateFile
        printErrors: false
        onLoaded: {
            root._installed = true;
            if (root._ready) debounce.restart();
        }
        onLoadFailed: root._installed = false
    }

    Timer { id: debounce; interval: 400; onTriggered: root._sync() }

    Process {
        id: syncProc
        onExited: (exitCode, exitStatus) => {
            syncProc.command = [];
            if (exitCode === 0)
                root._syncCount += 1;
            if (root._rerun) {
                root._rerun = false;
                debounce.restart();
            }
        }
    }
}
