import QtQuick
import Quickshell
import Quickshell.Io
import "../AudioCommands.js" as Cmd

// One audio endpoint (default output sink or default input source) driven by a CLI backend.
// Non-visual helper owned by AudioService (two instances: output + input).
// backend "none" = inert local state, so the UI still works without any audio tool.
Scope {
    id: ch

    property string kind: "sink"               // "sink" | "source"
    property string backend: "none"            // "pipewire" | "pulseaudio" | "none"
    property string placeholderName: "No device"
    property bool pollState: true              // poll volume/mute in background
    property bool pollName: true               // poll human-readable device name

    readonly property bool active: backend === "pipewire" || backend === "pulseaudio"
    readonly property bool available: active && !failed
    property real volume: 1.0
    property bool muted: false
    property string deviceName: placeholderName
    property bool failed: false                // last query failed (e.g. no default source)

    property real _pending: -1                 // latest slider value not yet sent

    onBackendChanged: {
        failed = false;
        deviceName = placeholderName;
        if (pollState)
            refreshState();
        if (pollName)
            refreshName();
    }
    onPlaceholderNameChanged: if (!active || deviceName === "") deviceName = placeholderName

    function setVolume(v) {
        const n = Number(v);
        volume = isFinite(n) ? Math.max(0, Math.min(1, n)) : 0;
        if (!active)
            return;
        _pending = volume;
        if (!throttle.running)
            throttle.start();                  // latest value, at most every 80 ms
    }

    function setMuted(b) {
        muted = !!b;
        if (!active)
            return;
        Quickshell.execDetached(Cmd.setMuted(backend, kind, muted));
        settle.restart();
    }

    function toggleMute() {
        setMuted(!muted);
    }

    function refreshState() {
        if (active && !stateProc.running)
            stateProc.running = true;
    }

    function refreshName() {
        if (active && !nameProc.running)
            nameProc.running = true;
    }

    function refresh() {
        refreshState();
        refreshName();
    }

    function _applyState(text) {
        if (throttle.running || settle.running)
            return;                            // a local change is in flight; don't jump back
        const st = Cmd.parseState(backend, text);
        if (!st)
            return;
        volume = Math.max(0, Math.min(1, st.volume));
        muted = st.muted;
    }

    Process {
        id: stateProc
        command: Cmd.getState(ch.backend, ch.kind)
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: ch._applyState(this.text) }
        onExited: (exitCode, exitStatus) => ch.failed = exitCode !== 0
    }

    Process {
        id: nameProc
        command: Cmd.getName(ch.backend, ch.kind)
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                const name = Cmd.parseName(ch.backend, this.text);
                ch.deviceName = name !== "" ? name : ch.placeholderName;
            }
        }
    }

    Timer {
        id: throttle
        interval: 80
        onTriggered: {
            if (ch._pending < 0 || !ch.active)
                return;
            Quickshell.execDetached(Cmd.setVolume(ch.backend, ch.kind, ch._pending));
            ch._pending = -1;
            settle.restart();
        }
    }

    // Re-read the real state shortly after the last local change.
    Timer {
        id: settle
        interval: 400
        onTriggered: ch.refreshState()
    }

    Timer {
        interval: 2000
        repeat: true
        running: ch.active && ch.pollState
        onTriggered: ch.refreshState()
    }

    Timer {
        interval: 15000
        repeat: true
        running: ch.active && ch.pollName
        onTriggered: ch.refreshName()
    }
}
