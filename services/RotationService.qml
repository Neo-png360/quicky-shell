pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen auto-rotation backed by `monitor-sensor --accel` (iio-sensor-proxy) and `wlr-randr`.
// The sensor watcher runs strictly while `enabled` is true (zero wakeups when off).
Singleton {
    id: root

    readonly property bool enabled: !!ConfigService.options.autoRotate
    readonly property string orientation: _orientation       // "normal" | "90" | "180" | "270"
    readonly property string outputName: {
        const cfg = String(ConfigService.options.rotationOutput ?? "").trim();
        return cfg !== "" ? cfg : TouchService.internalOutput;
    }
    readonly property bool sensorAvailable: TouchService.hasMonitorSensor && !_noSensor
    readonly property bool randrAvailable: TouchService.hasWlrRandr && !_noRandr
    readonly property bool available: sensorAvailable && randrAvailable && outputName !== ""
    readonly property bool manualAvailable: randrAvailable && outputName !== ""
    readonly property string statusText: {
        if (!TouchService.probed) return "…";
        if (!TouchService.hasWlrRandr || _noRandr) return "No wlr-randr";
        if (!TouchService.hasMonitorSensor || _noSensor) return "No sensor";
        if (outputName === "") return "No display";
        if (!enabled) return "Off";
        if (orientation === "90") return "90°";
        if (orientation === "180") return "180°";
        if (orientation === "270") return "270°";
        return "On";
    }

    property string _orientation: "normal"
    property string _pending: ""
    property bool _noSensor: false
    property bool _noRandr: false
    property bool _warned: false
    property int _backoff: 3000

    function normalizeOrientation(raw) {
        const s = String(raw ?? "").trim().toLowerCase();
        if (s === "normal" || s === "0") return "normal";
        if (s === "left-up" || s === "left" || s === "90") return "90";
        if (s === "bottom-up" || s === "inverted" || s === "180") return "180";
        if (s === "right-up" || s === "right" || s === "270") return "270";
        return "";
    }

    function setEnabled(on) {
        const next = !!on;
        ConfigService.set("autoRotate", next);
        ConfigService.saveNow();
        if (!next) {
            debounce.stop();
            restartTimer.stop();
            root._pending = "";
        } else {
            root._noSensor = false;
            root._backoff = 3000;
            if (!sensorProc.running && root.available) sensorProc.running = true;
        }
    }

    function toggle() {
        if (!root.enabled && !root.available) return;
        root.setEnabled(!root.enabled);
    }

    function setOrientation(raw) {
        const tr = root.normalizeOrientation(raw);
        if (tr === "" || !root.manualAvailable) return;
        root._apply(tr);
    }

    function reset() { root.setOrientation("normal"); }

    function _apply(transform) {
        const out = root.outputName;
        if (out === "" || transform === "") return;
        if (transform === root._orientation && !applyProc.running) return;
        root._orientation = transform;
        if (applyProc.running) applyProc.running = false;
        applyProc.command = ["wlr-randr", "--output", out, "--transform", transform];
        applyProc.running = true;
    }

    function _handleLine(line) {
        const s = String(line ?? "");
        if (/no accelerometer/i.test(s)) {
            root._noSensor = true;
            if (root.enabled) ConfigService.set("autoRotate", false);
            return;
        }
        const m = s.match(/orientation(?:\s+changed)?:\s*([a-z-]+)/i);
        if (!m) return;
        const tr = root.normalizeOrientation(m[1]);
        if (tr === "" || tr === root._orientation) return;
        root._pending = tr;
        debounce.restart();
    }

    function _onWatcherStopped() {
        if (!sensorProc.began) {
            root._noSensor = true;
            if (!root._warned) {
                console.warn("[RotationService] monitor-sensor could not start");
                root._warned = true;
            }
            return;
        }
        sensorProc.began = false;
        if (root.enabled && root.available) {
            restartTimer.interval = root._backoff;
            restartTimer.restart();
            root._backoff = Math.min(30000, root._backoff * 2);
        }
    }

    Process {
        id: sensorProc
        property bool began: false
        command: ["monitor-sensor", "--accel"]
        environment: ({ LC_ALL: "C" })
        running: root.enabled && root.available
        stdout: SplitParser { splitMarker: "\n"; onRead: data => root._handleLine(data) }
        stderr: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (/no accelerometer|not available|could not/i.test(String(data ?? "")))
                    root._noSensor = true;
            }
        }
        onStarted: {
            sensorProc.began = true;
            root._backoff = 3000;
            root._warned = false;
        }
        onRunningChanged: if (!sensorProc.running) root._onWatcherStopped()
    }

    Process {
        id: applyProc
        property bool began: false
        onStarted: applyProc.began = true
        onRunningChanged: {
            if (applyProc.running) return;
            if (!applyProc.began) root._noRandr = true;
            applyProc.began = false;
        }
    }

    Timer {
        id: debounce
        interval: 250
        onTriggered: {
            const tr = root._pending;
            root._pending = "";
            if (tr !== "" && root.enabled) root._apply(tr);
        }
    }

    Timer {
        id: restartTimer
        onTriggered: if (root.enabled && root.available && !sensorProc.running) sensorProc.running = true
    }
}
