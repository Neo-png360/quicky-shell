pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "network"

// Wi-Fi + wired state. Wi-Fi is off until ConfigService.options.liveNetwork is true (or toggled
// on from NetworkMenu), then nmcli polls Wi-Fi; Ethernet (WiredStatus) stays active via sysfs.
Singleton {
    id: root

    readonly property bool live: ConfigService.options.liveNetwork
    readonly property bool wiredConnected: wired.connected
    readonly property string wiredName: wired.connection
    readonly property bool wifiEnabled: _wifiEnabled
    readonly property var networks: _wifiEnabled ? _networks : []
    readonly property var _activeNet: networks.find(n => n.active) ?? null
    readonly property bool connected: _activeNet !== null
    readonly property string ssid: _activeNet?.ssid ?? ""
    readonly property int strength: _activeNet?.strength ?? 0
    readonly property bool scanning: _scanning
    readonly property bool busy: _busy

    // No fake networks: without liveNetwork Wi-Fi stays off and the list is empty.
    property var _networks: []                 // always replaced, never mutated in place
    property bool _wifiEnabled: false
    property bool _scanning: false
    property bool _busy: false
    property string _actionText: ""
    property bool _broken: false               // nmcli could not be started: keep current state
    property bool _warned: false
    property int _menuOpenCount: 0
    property string _lastListText: ""
    readonly property bool _polling: live && !_broken
    readonly property bool _detailActive: _menuOpenCount > 0
    readonly property bool _needed: _detailActive || ConfigService.statusBadgeShown("network")

    onLiveChanged: {
        root._broken = root._warned = false;
        root._lastListText = "";
        if (!root.live) { root._networks = []; root._wifiEnabled = false; }
    }
    onWiredConnectedChanged: if (!root.wiredConnected && root._polling && root._needed) root.refresh()

    function setMenuOpen(open) {
        const prev = root._menuOpenCount;
        root._menuOpenCount = Math.max(0, prev + (open ? 1 : -1));
        if (prev === 0 && root._menuOpenCount > 0) root.refresh();
    }

    function setWifiEnabled(b) {
        if (b && !root.live) ConfigService.set("liveNetwork", true);
        if (root._polling && !root._run(["nmcli", "radio", "wifi", b ? "on" : "off"])) return;
        root._wifiEnabled = !!b;
    }
    function toggleWifi() { root.setWifiEnabled(!root._wifiEnabled); }

    function scan() {
        if (root._scanning || !root._wifiEnabled) return;
        if (root._polling && !root._run(["nmcli", "device", "wifi", "rescan"])) return;
        root._scanning = true;
        scanTimer.restart();
    }

    function connect(ssid) {
        const name = String(ssid ?? "");
        if (name === "" || !root._wifiEnabled) return;
        if (root._polling) root._run(["nmcli", "device", "wifi", "connect", name]);
        else root._networks = root._sorted(root._networks.map(n => Object.assign({}, n, { active: n.ssid === name })));
    }

    function disconnect() {
        const name = root.ssid;
        if (name === "") return;
        if (root._polling) root._run(["nmcli", "connection", "down", "id", name]);
        else root._networks = root._networks.map(n => Object.assign({}, n, { active: false }));
    }

    function _startList() {
        if (!root._wifiEnabled || listProc.running) return;
        listProc.outText = null; listProc.code = -1; listProc.running = true;
    }

    function refresh() {
        if (!root._polling || (!root._detailActive && root.wiredConnected)) return;
        if (!radioProc.running) radioProc.running = true;
        root._startList();
    }

    function _run(cmd) {
        if (root._busy) return false;
        root._busy = true; root._actionText = cmd.join(" ");
        actionProc.command = cmd; actionProc.running = true;
        return true;
    }

    function _warnOnce(msg) {
        if (!root._warned) console.warn("[NetworkService]", msg, "- keeping current state");
        root._warned = true;
    }

    // Process.started never fires when the binary is missing: detect that and stop polling.
    function _checkStart(proc) {
        if (proc.running) return;
        if (!proc.began) { root._warnOnce("could not start nmcli (is NetworkManager installed?)"); root._broken = true; root._wifiEnabled = false; }
        proc.began = false;
    }

    function _parseRadio(text) {
        const s = String(text ?? "").trim();
        if (root._busy || (s !== "enabled" && s !== "disabled" && s !== "missing")) return;
        const was = root._wifiEnabled;
        root._wifiEnabled = s === "enabled";
        if (!was && root._wifiEnabled) root._startList();
    }

    // Apply the list once BOTH the output and the exit code have arrived (their order may vary).
    function _applyList() {
        if (listProc.outText === null || listProc.code < 0) return;
        const ok = listProc.code === 0, text = listProc.outText;
        listProc.outText = null; listProc.code = -1;
        if (!ok) { root._warnOnce("`nmcli device wifi list` failed"); return; }
        if (root._busy || text === root._lastListText) return;
        root._lastListText = text;
        root._networks = root._parseList(text);
    }

    // nmcli -t: fields separated by ':'; literal ':' and '\' are escaped as '\:' and '\\'.
    function _splitTerse(line) {
        return line.replace(/\\\\/g, "\u0001").replace(/\\:/g, "\u0002").split(":")
                   .map(s => s.replace(/\u0002/g, ":").replace(/\u0001/g, "\\"));
    }

    // ACTIVE:SSID:SIGNAL:SECURITY -> unique SSIDs (strongest kept), active first, then by signal.
    function _parseList(text) {
        const best = {};
        for (const line of String(text ?? "").split("\n")) {
            const f = root._splitTerse(line.replace(/\r$/, ""));
            if (f.length < 4 || f[1] === "") continue;
            const sec = f[3].trim();
            const e = { ssid: f[1], strength: Math.max(0, Math.min(100, parseInt(f[2], 10) || 0)),
                        secure: sec !== "" && sec !== "--", active: f[0] === "yes" };
            const p = Object.prototype.hasOwnProperty.call(best, e.ssid) ? best[e.ssid] : null;
            best[e.ssid] = p ? Object.assign({}, e.strength > p.strength ? e : p, { active: e.active || p.active }) : e;
        }
        return root._sorted(Object.keys(best).map(k => best[k]));
    }

    function _sorted(list) {
        return list.slice().sort((a, b) => (b.active - a.active) || (b.strength - a.strength));
    }

    Process {
        id: radioProc
        property bool began: false
        command: ["nmcli", "-t", "-f", "WIFI", "radio"]
        environment: ({ LC_ALL: "C.UTF-8" })
        stdout: StdioCollector { onStreamFinished: root._parseRadio(this.text) }
        onStarted: radioProc.began = true
        onRunningChanged: root._checkStart(radioProc)
    }

    Process {
        id: listProc
        property bool began: false
        property var outText: null
        property int code: -1
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "no"]
        environment: ({ LC_ALL: "C.UTF-8" })
        stdout: StdioCollector { onStreamFinished: { listProc.outText = this.text; root._applyList(); } }
        onStarted: listProc.began = true
        onExited: (exitCode, exitStatus) => { listProc.code = exitCode; root._applyList(); }
        onRunningChanged: root._checkStart(listProc)
    }

    Process {
        id: actionProc
        property bool began: false
        environment: ({ LC_ALL: "C.UTF-8" })
        onStarted: actionProc.began = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) console.warn("[NetworkService]", root._actionText, "exited with code", exitCode);
        }
        onRunningChanged: {
            root._checkStart(actionProc);
            if (actionProc.running) return;
            root._busy = false;
            if (!root._scanning) root.refresh();
        }
    }

    Timer { id: scanTimer; interval: 2500; onTriggered: { root._scanning = false; root._lastListText = ""; root.refresh(); } }
    Timer { interval: root._detailActive ? 10000 : 20000; repeat: true; triggeredOnStart: true; running: root._polling && root._needed; onTriggered: root.refresh() }
    WiredStatus { id: wired; active: root._needed; useNm: root.live; detailActive: root._detailActive }
}
