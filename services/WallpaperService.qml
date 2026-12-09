pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Applies desktop wallpapers via swaybg (scripts/set-wallpaper.sh).
// Clicking a theme in StartThemePage applies both its colors and matching wallpaper,
// flushes config.json immediately, and restores the saved wallpaper reliably on reboot
// (watching both startup and async config loads, with a short settle delay so MangoWM
// outputs and any earlier autostart.conf swaybg have settled first).
Singleton {
    id: root

    readonly property string currentWallpaper: String(ConfigService.options.themeWallpaper ?? "").trim()
    readonly property bool busy: applyProc.running
    readonly property string lastError: _lastError
    readonly property string _scriptPath: Quickshell.shellPath("scripts/set-wallpaper.sh")

    property string _lastError: ""
    property string _errBuf: ""
    property string _lastApplied: ""
    property string _pendingPath: ""
    property string _runningPath: ""
    property int _restoreAttempts: 0

    function _normalizeRaw(rawPath) {
        const w = String(rawPath ?? "").trim();
        return w === "assets/wallpapers/pink.png" ? "assets/wallpapers/cupcake.png" : w;
    }

    function applyTheme(name) {
        ConfigService.applyPreset(name);
        const raw = root._normalizeRaw(ThemePresets.wallpaperRaw(name));
        if (raw === "") {
            ConfigService.saveNow();
            return;
        }
        restoreTimer.stop();
        root._restoreAttempts = 0;
        ConfigService.set("themeWallpaper", raw);
        ConfigService.saveNow();
        root.applyRaw(raw);
    }

    function applyRaw(rawPath) {
        const resolved = ThemePresets.resolveWallpaperPath(root._normalizeRaw(rawPath));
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
        root._runningPath = resolvedPath;
        applyProc.command = ["bash", root._scriptPath, resolvedPath, "fill"];
        applyProc.running = true;
    }

    function _scheduleRestore(delayMs) {
        const saved = root._normalizeRaw(root.currentWallpaper);
        if (saved === "")
            return;
        const resolved = ThemePresets.resolveWallpaperPath(saved);
        if (resolved === "" || resolved === root._lastApplied)
            return;
        restoreTimer.interval = delayMs;
        restoreTimer.restart();
    }

    Component.onCompleted: root._scheduleRestore(1000)
    onCurrentWallpaperChanged: root._scheduleRestore(600)

    Timer {
        id: restoreTimer
        interval: 1000
        onTriggered: {
            const saved = root._normalizeRaw(root.currentWallpaper);
            if (saved !== "")
                root.applyRaw(saved);
        }
    }

    Process {
        id: applyProc
        stderr: StdioCollector {
            onStreamFinished: root._errBuf = String(this.text || "").trim()
        }
        onExited: (exitCode, exitStatus) => {
            const donePath = root._runningPath;
            root._runningPath = "";
            applyProc.command = [];
            if (exitCode !== 0) {
                root._lastError = root._errBuf || ("Failed to set wallpaper (exit " + exitCode + ")");
                console.warn("[WallpaperService]", root._lastError);
                // Retry once on early boot failures (e.g. compositor still initializing).
                if (exitCode !== 127 && root._pendingPath === "" && root._restoreAttempts < 2) {
                    root._restoreAttempts += 1;
                    root._scheduleRestore(1500);
                }
            } else {
                root._lastError = "";
                root._lastApplied = donePath;
                root._restoreAttempts = 0;
            }
            if (root._pendingPath !== "") {
                const next = root._pendingPath;
                root._pendingPath = "";
                root._run(next);
            }
        }
    }
}
