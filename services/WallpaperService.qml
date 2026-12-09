pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Applies desktop wallpapers via swaybg (scripts/set-wallpaper.sh).
// Clicking a theme in StartThemePage applies both its colors and matching wallpaper,
// and persists themeWallpaper so it restores cleanly on shell restart.
Singleton {
    id: root

    readonly property string currentWallpaper: ConfigService.options.themeWallpaper
    readonly property bool busy: applyProc.running
    readonly property string lastError: _lastError
    readonly property string _scriptPath: Quickshell.shellPath("scripts/set-wallpaper.sh")

    property string _lastError: ""
    property string _errBuf: ""
    property string _pendingPath: ""

    function applyTheme(name) {
        ConfigService.applyPreset(name);
        const raw = ThemePresets.wallpaperRaw(name);
        if (raw === "")
            return;
        ConfigService.set("themeWallpaper", raw);
        root.applyRaw(raw);
    }

    function applyRaw(rawPath) {
        const resolved = ThemePresets.resolveWallpaperPath(rawPath);
        if (resolved === "")
            return;
        root._lastError = "";
        if (applyProc.running) {
            root._pendingPath = resolved;
            return;
        }
        root._run(resolved);
    }

    function _run(resolvedPath) {
        root._errBuf = "";
        applyProc.command = ["bash", root._scriptPath, resolvedPath, "fill"];
        applyProc.running = true;
    }

    Component.onCompleted: {
        const saved = String(ConfigService.options.themeWallpaper ?? "").trim();
        if (saved !== "")
            root.applyRaw(saved);
    }

    Process {
        id: applyProc
        stderr: StdioCollector {
            onStreamFinished: root._errBuf = String(this.text || "").trim()
        }
        onExited: (exitCode, exitStatus) => {
            applyProc.command = [];
            if (exitCode !== 0) {
                root._lastError = root._errBuf || ("Failed to set wallpaper (exit " + exitCode + ")");
                console.warn("[WallpaperService]", root._lastError);
            } else {
                root._lastError = "";
            }
            if (root._pendingPath !== "") {
                const next = root._pendingPath;
                root._pendingPath = "";
                root._run(next);
            }
        }
    }
}
