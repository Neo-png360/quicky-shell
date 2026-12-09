pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Builds and live-applies a Windows 11-styled cursor theme matching the active Quicky theme
// (via scripts/sync-cursor-theme.sh -> MangoWM, GTK 3/4, gsettings, XWayland & greetd).
Singleton {
    id: root

    readonly property var o: ConfigService.options
    readonly property bool enabled: o.syncCursorTheme
    readonly property string scriptPath: Quickshell.shellPath("scripts/sync-cursor-theme.sh")
    readonly property string shellDir: Quickshell.shellPath(".")
    readonly property string syncKey: enabled
        ? [o.themePreset, o.cursorSize, o.colorBadgeFill, o.colorIslandBg,
           o.colorAccent, o.colorUrgent, o.colorText].join("|")
        : "off"

    property bool _ready: false
    property string _lastApplied: ""
    property string _pendingKey: ""
    property bool _rerun: false

    Component.onCompleted: {
        root._ready = true;
        if (root.enabled)
            debounce.restart();
    }

    onSyncKeyChanged: {
        if (root._ready)
            debounce.restart();
    }

    function syncNow() {
        debounce.stop();
        root._lastApplied = "";
        root._launch();
    }

    function _launch() {
        if (syncProc.running) {
            root._rerun = true;
            return;
        }
        const key = root.syncKey;
        if (key === root._lastApplied)
            return;
        root._pendingKey = key;
        syncProc.command = root.enabled
            ? [
                "bash", root.scriptPath, "apply",
                root.shellDir,
                String(o.themePreset || "Custom"),
                String(o.cursorSize || 24),
                String(o.colorBadgeFill),
                String(o.colorIslandBg),
                String(o.colorAccent),
                String(o.colorUrgent),
                String(o.colorText)
            ]
            : ["bash", root.scriptPath, "clear"];
        syncProc.running = true;
    }

    Process {
        id: syncProc
        stderr: StdioCollector {
            onStreamFinished: {
                const err = String(this.text || "").trim();
                if (err !== "")
                    console.warn("[CursorThemeService]", err);
            }
        }
        onExited: (exitCode, exitStatus) => {
            syncProc.command = [];
            if (exitCode === 0)
                root._lastApplied = root._pendingKey;
            else
                console.warn("[CursorThemeService] sync-cursor-theme.sh exited with code", exitCode);
            if (root._rerun) {
                root._rerun = false;
                debounce.restart();
            }
        }
    }

    // Batch preset switches and color-picker drags into one cursor rebuild + reload.
    Timer {
        id: debounce
        interval: 300
        onTriggered: root._launch()
    }
}
