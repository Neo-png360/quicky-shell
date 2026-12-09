pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Automatically keeps /var/lib/quicky-greeter/theme.json & wallpaper.img in sync with
// Quicky's active theme and wallpaper (no-op when Quicky Login Manager isn't installed).
Singleton {
    id: root

    readonly property var o: ConfigService.options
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
        o.borderWidth, o.borderOpacity, o.windowOpacity, o.iconPack, root._resolvedWall
    ].join("|")

    property bool _ready: false
    property string _lastSynced: ""
    property bool _rerun: false

    Component.onCompleted: {
        root._ready = true;
        debounce.restart();
    }

    onSyncKeyChanged: if (root._ready) debounce.restart()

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
            defaultUser: Quickshell.env("USER") || ""
        }, null, 2);
    }

    function _sync() {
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

    Timer { id: debounce; interval: 400; onTriggered: root._sync() }

    Process {
        id: syncProc
        onExited: (exitCode, exitStatus) => {
            syncProc.command = [];
            if (root._rerun) {
                root._rerun = false;
                debounce.restart();
            }
        }
    }
}
