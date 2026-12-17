pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard backlight control via `brightnessctl` (leds class, *kbd_backlight*) and sysfs.
// Supports both stepped backlights (e.g. max 2 or 3) and fine-grained ones (e.g. 100/255/512).
Singleton {
    id: root

    readonly property bool available: _max > 0 && _device !== "" && !_missing
    readonly property real level: _max > 0 ? Math.max(0, Math.min(1, _raw / _max)) : 0
    readonly property int rawValue: _raw
    readonly property int maxBrightness: _max
    readonly property string device: _device
    readonly property bool stepped: _max > 0 && _max <= 10

    property int _raw: 0
    property int _max: 0
    property int _lastNonZero: 1
    property string _device: ""
    property bool _missing: false
    property bool _sysFailed: false
    property int _pendingRaw: -1
    readonly property bool _canSysfs: _max > 0 && !_sysFailed && /^[A-Za-z0-9._:-]+$/.test(_device)

    function setRaw(n) {
        if (!root.available) return;
        const clamped = Math.max(0, Math.min(root._max, Math.round(Number(n) || 0)));
        if (clamped > 0) root._lastNonZero = clamped;
        root._raw = clamped;
        root._pendingRaw = clamped;
        if (!throttle.running) {
            root._apply();
            throttle.start();
        }
    }

    function setLevel(v) {
        if (!root.available) return;
        const x = Math.max(0, Math.min(1, Number(v) || 0));
        root.setRaw(Math.round(x * root._max));
    }

    function changeLevel(delta) {
        if (!root.available) {
            if (!root._missing) root.refresh();
            return;
        }
        const d = Number(delta) || 0;
        if (d === 0) return;
        if (root.stepped)
            root.setRaw(root._raw + (d > 0 ? 1 : -1));
        else
            root.setLevel(root.level + d);
    }

    function toggle() {
        if (!root.available) return;
        if (root._raw > 0) {
            root._lastNonZero = root._raw;
            root.setRaw(0);
        } else {
            root.setRaw(Math.max(1, Math.min(root._max, root._lastNonZero || root._max)));
        }
    }

    function refresh() {
        if (root._missing || throttle.running || settle.running) return;
        if (root._canSysfs) sysFile.reload();
        else if (!getProc.running) getProc.running = true;
    }

    function _apply() {
        if (root._pendingRaw < 0 || root._device === "") return;
        Quickshell.execDetached([
            "brightnessctl", "-q", "-c", "leds", "-d", root._device, "set", String(root._pendingRaw)
        ]);
        root._pendingRaw = -1;
        settle.restart();
    }

    function _applyCur(cur) {
        if (!isFinite(cur) || !(root._max > 0)) return;
        if (!throttle.running && !settle.running) {
            const c = Math.max(0, Math.min(root._max, Math.round(cur)));
            root._raw = c;
            if (c > 0) root._lastNonZero = c;
        }
    }

    function _parseList(text) {
        const lines = String(text ?? "").trim().split("\n");
        let chosen = null;
        for (let i = 0; i < lines.length; i++) {
            const f = lines[i].split(",");
            if (f.length < 5) continue;
            const name = f[0].trim();
            if (!/kbd_backlight|kbd-backlight|keyboard.*backlight/i.test(name)) continue;
            const cur = Number(f[2].trim());
            const max = Number(f[4].trim());
            if (!isFinite(cur) || !(max > 0)) continue;
            chosen = { name, cur, max };
            break;
        }
        if (!chosen) {
            root._missing = true;
            return;
        }
        root._device = chosen.name;
        root._max = chosen.max;
        root._applyCur(chosen.cur);
    }

    FileView {
        id: sysFile
        path: root._canSysfs ? "/sys/class/leds/" + root._device + "/brightness" : ""
        printErrors: false
        onLoaded: {
            const s = String(sysFile.text() ?? "").trim();
            if (s !== "") root._applyCur(Number(s));
        }
        onLoadFailed: {
            if (sysFile.path === "") return;
            root._sysFailed = true;
            if (!root._missing && !getProc.running) getProc.running = true;
        }
    }

    Process {
        id: getProc
        property bool began: false
        command: ["brightnessctl", "-m", "-l", "-c", "leds"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parseList(this.text) }
        onStarted: getProc.began = true
        onExited: code => { if (code !== 0 && root._max === 0) root._missing = true; }
        onRunningChanged: {
            if (getProc.running) return;
            if (!getProc.began) root._missing = true;
            getProc.began = false;
        }
    }

    Timer {
        id: throttle
        interval: 80
        onTriggered: {
            if (root._pendingRaw >= 0) {
                root._apply();
                throttle.restart();
            }
        }
    }

    Timer { id: settle; interval: 600; onTriggered: root.refresh() }
}
