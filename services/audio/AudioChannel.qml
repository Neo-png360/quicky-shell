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
    property var devices: []                   // [{ id, name, active }], populated while menu is open
    property bool failed: false                // last query failed (e.g. no default source)

    property real _pending: -1                 // latest slider value not yet sent
    property string _lastDevicesSig: ""

    onPollStateChanged: if (pollState) refreshState()
    onBackendChanged: {
        failed = false;
        deviceName = placeholderName;
        devices = [];
        _lastDevicesSig = "";
        if (pollState)
            refreshState();
        if (pollName) {
            refreshName();
            refreshDevices();
        }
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

    function setDefault(id) {
        const targetId = String(id ?? "");
        if (!active || targetId === "")
            return;
        const picked = ch.devices.find(d => d.id === targetId);
        if (picked) {
            ch.deviceName = picked.name;
            ch.devices = ch.devices.map(d => ({ id: d.id, name: d.name, active: d.id === targetId }));
            ch._lastDevicesSig = "";
        }
        Quickshell.execDetached(Cmd.setDefault(backend, kind, targetId));
        settle.restart();
    }

    function refreshState() {
        if (active && !stateProc.running)
            stateProc.running = true;
    }

    function refreshName() {
        if (active && !nameProc.running)
            nameProc.running = true;
    }

    function refreshDevices() {
        if (active && !listProc.running)
            listProc.running = true;
    }

    function clearDevices() {
        ch.devices = [];
        ch._lastDevicesSig = "";
    }

    function refresh() {
        refreshState();
        refreshName();
        if (pollName)
            refreshDevices();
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

    Process {
        id: listProc
        command: Cmd.listDevices(ch.backend, ch.kind)
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                const list = Cmd.parseDevices(ch.backend, ch.kind, this.text);
                const sig = list.map(d => d.id + "\u0001" + d.name + "\u0001" + (d.active ? "1" : "0")).join("\u0002");
                if (sig !== ch._lastDevicesSig) {
                    ch._lastDevicesSig = sig;
                    ch.devices = list;
                }
                const def = list.find(d => d.active);
                if (def && def.name !== "")
                    ch.deviceName = def.name;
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
        onTriggered: {
            ch.refreshState();
            if (ch.pollName) {
                ch.refreshName();
                ch.refreshDevices();
            }
        }
    }

    Timer {
        interval: 2500
        repeat: true
        running: ch.active && ch.pollState
        onTriggered: ch.refreshState()
    }

    Timer {
        interval: 15000
        repeat: true
        running: ch.active && ch.pollName
        onTriggered: {
            ch.refreshName();
            ch.refreshDevices();
        }
    }
}
