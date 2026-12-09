pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Live audio spectrum bars from `cava` (via scripts/cava-stream.sh).
// Runs ONLY while acquired by an open UI (e.g. SpotifyMenu) and audio is playing,
// so idle memory/CPU cost is zero.
Singleton {
    id: root

    readonly property int barCount: 28
    readonly property bool available: _available
    readonly property bool active: _holders > 0 && SpotifyService.isPlaying && _available
    readonly property var bars: _bars

    property int _holders: 0
    property bool _available: true
    property var _bars: _zeros()
    property string _errText: ""
    readonly property string _scriptPath: Quickshell.shellPath("scripts/cava-stream.sh")

    function _zeros() {
        const a = [];
        for (let i = 0; i < root.barCount; i++)
            a.push(0);
        return a;
    }

    function acquire() {
        root._holders += 1;
        root._sync();
    }

    function release() {
        root._holders = Math.max(0, root._holders - 1);
        root._sync();
    }

    function _sync() {
        if (root.active) {
            if (!cavaProc.running && !retryTimer.running) {
                root._errText = "";
                cavaProc.command = ["bash", root._scriptPath, String(root.barCount), "45"];
                cavaProc.running = true;
            }
        } else {
            retryTimer.stop();
            if (cavaProc.running)
                cavaProc.running = false;
            root._bars = root._zeros();
        }
    }

    function _onLine(line) {
        if (!root.active)
            return;
        const parts = String(line ?? "").trim().split(";");
        if (parts.length < 4)
            return;
        const out = [];
        for (let i = 0; i < root.barCount; i++) {
            const v = parseInt(parts[i], 10);
            out.push(isNaN(v) ? 0 : Math.max(0, Math.min(1, v / 100)));
        }
        root._bars = out;
    }

    onActiveChanged: root._sync()

    Process {
        id: cavaProc
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => root._onLine(line)
        }
        stderr: StdioCollector {
            onStreamFinished: root._errText = String(this.text || "").trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 127) {
                root._available = false;
                root._bars = root._zeros();
                return;
            }
            if (root.active) {
                if (root._errText !== "")
                    console.warn("[CavaService]", root._errText);
                root._bars = root._zeros();
                retryTimer.restart();
            }
        }
    }

    Timer {
        id: retryTimer
        interval: 2500
        onTriggered: root._sync()
    }
}
