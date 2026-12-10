pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen backlight through `brightnessctl` (the backlight device it picks first).
// `available` is false when brightnessctl is missing or there is no backlight (external
// monitors / desktops); the badge then hides and polling stops. Never sets 0 %.
Singleton {
    id: root

    readonly property bool available: _max > 0 && !_missing
    readonly property real brightness: _value          // 0..1
    readonly property string device: _device

    property real _value: 0
    property int _max: 0
    property string _device: ""
    property bool _missing: false
    property bool _sysFailed: false
    property real _pending: -1
    property real _pendingDelta: 0
    readonly property bool _canSysfs: _max > 0 && !_sysFailed && /^[A-Za-z0-9._:-]+$/.test(_device)
    readonly property bool polling: available && ConfigService.statusBadgeShown("brightness")

    onPollingChanged: if (root.polling) root.refresh()

    function setBrightness(v) {
        if (!root.available)
            return;
        const x = Math.max(0.01, Math.min(1, Number(v) || 0));
        root._value = x;                               // optimistic
        root._pending = x;
        if (!throttle.running) {
            root._apply();
            throttle.start();
        }
    }
    function changeBrightness(delta) {
        const d = Number(delta) || 0;
        if (!root.available) {
            if (!root._missing) {
                root._pendingDelta += d;
                root.refresh();
            }
            return;
        }
        root.setBrightness(root._value + d);
    }

    function refresh() {
        if (root._missing || throttle.running || settle.running)
            return;
        if (root._canSysfs)
            sysFile.reload();
        else if (!getProc.running)
            getProc.running = true;
    }

    function _apply() {
        if (root._pending < 0)
            return;
        Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(root._pending * 100) + "%"]);
        root._pending = -1;
        settle.restart();
    }

    function _applyCur(cur) {
        if (isNaN(cur) || !(root._max > 0))
            return;
        if (!throttle.running && !settle.running)
            root._value = Math.max(0, Math.min(1, cur / root._max));
        if (root._pendingDelta !== 0) {
            const d = root._pendingDelta;
            root._pendingDelta = 0;
            root.setBrightness(root._value + d);
        }
    }

    // `brightnessctl -m -c backlight` → "amdgpu_bl1,backlight,120,47%,255"
    function _parse(text) {
        const f = String(text ?? "").trim().split("\n")[0].split(",");
        if (f.length < 5)
            return;
        const cur = Number(f[2]), max = Number(f[4]);
        if (!(max > 0))
            return;
        root._device = f[0];
        root._max = max;
        root._applyCur(cur);
    }

    // In-process sysfs read avoids forking brightnessctl during background polling.
    FileView {
        id: sysFile
        path: root._canSysfs ? "/sys/class/backlight/" + root._device + "/brightness" : ""
        printErrors: false
        onLoaded: root._applyCur(Number(String(sysFile.text() ?? "").trim()))
        onLoadFailed: {
            if (sysFile.path === "")
                return;
            root._sysFailed = true;
            if (!root._missing && !getProc.running)
                getProc.running = true;
        }
    }

    Process {
        id: getProc
        property bool began: false
        command: ["brightnessctl", "-m", "-c", "backlight"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parse(this.text) }
        onStarted: getProc.began = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root._max === 0)
                root._missing = true;
        }
        onRunningChanged: {
            if (getProc.running)
                return;
            if (!getProc.began)
                root._missing = true;
            getProc.began = false;
        }
    }

    // While a slider drags: at most one brightnessctl call per 80 ms.
    Timer {
        id: throttle
        interval: 80
        onTriggered: root._apply()
    }

    // Re-read after a change has had time to apply.
    Timer {
        id: settle
        interval: 600
        onTriggered: root.refresh()
    }

    readonly property bool badgeShown: ConfigService.statusBadgeShown("brightness")
    onBadgeShownChanged: if (root.badgeShown) root.refresh()

    // Probe on startup only if the brightness badge is enabled (avoids wasted fork on desktop PCs).
    Component.onCompleted: if (root.badgeShown) root.refresh()

    Timer {
        interval: 3000
        repeat: true
        running: root.polling
        onTriggered: root.refresh()
    }
}
