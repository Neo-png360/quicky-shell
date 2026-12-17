pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Detects touchscreen, accelerometer, convertible chassis, and internal panel, and keeps
// ~/.config/mango/cfg/quicky-tablet.conf in sync (touch_enable, mouse emulation, output map,
// tablet_on/tablet_off switchbinds) via scripts/sync-mango-tablet.sh.
Singleton {
    id: root

    readonly property bool probed: _probed
    readonly property bool hasTouchscreen: _hasTouchscreen
    readonly property var touchDevices: _devices
    readonly property string primaryDevice: _devices.length > 0 ? String(_devices[0]) : ""
    readonly property bool hasAccelerometer: _hasAccelerometer
    readonly property bool isConvertible: _isConvertible
    readonly property bool tabletMode: _tabletMode
    readonly property string internalOutput: _resolveInternal()
    readonly property string targetOutput: {
        const cfg = String(ConfigService.options.touchMonitor ?? "").trim();
        return cfg !== "" ? cfg : internalOutput;
    }
    readonly property bool enabled: !!ConfigService.options.touchEnabled
    readonly property bool mouseEmulation: !!ConfigService.options.touchMouseEmulation
    readonly property bool synced: _synced
    readonly property bool hasMonitorSensor: _hasMonitorSensor
    readonly property bool hasWlrRandr: _hasWlrRandr
    readonly property bool hasWtype: _hasWtype
    readonly property bool hasYdotool: _hasYdotool
    readonly property string statusText: {
        if (!_probed) return "Scanning…";
        if (!_hasTouchscreen) return "Not detected";
        const dev = primaryDevice || "Touchscreen";
        const out = targetOutput !== "" ? " · " + targetOutput : "";
        return enabled ? dev + out : dev + " (Disabled)";
    }

    property bool _probed: false
    property bool _hasTouchscreen: false
    property var _devices: []
    property bool _hasAccelerometer: false
    property bool _isConvertible: false
    property bool _tabletMode: false
    property string _detectedInternal: ""
    property bool _hasMonitorSensor: false
    property bool _hasWlrRandr: false
    property bool _hasWtype: false
    property bool _hasYdotool: false
    property bool _synced: false
    property string _lastSyncKey: ""
    property string _pendingSyncKey: ""
    property bool _syncRerun: false

    readonly property string _detectScript: Quickshell.shellPath("scripts/detect-touch.sh")
    readonly property string _syncScript: Quickshell.shellPath("scripts/sync-mango-tablet.sh")
    readonly property bool _shouldSync: _hasTouchscreen || _isConvertible
    readonly property string syncKey: _shouldSync
        ? [enabled ? "1" : "0", mouseEmulation ? "1" : "0", targetOutput].join("|")
        : ""

    function _resolveInternal() {
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            const n = String(screens[i]?.name ?? "");
            if (/^(eDP|LVDS|DSI)-/i.test(n)) return n;
        }
        if (root._detectedInternal !== "") return root._detectedInternal;
        return screens.length > 0 ? String(screens[0]?.name ?? "") : "";
    }

    function refresh() {
        if (!detectProc.running) detectProc.running = true;
    }

    function setTabletMode(on) {
        const next = !!on;
        if (next === root._tabletMode) return;
        root._tabletMode = next;
        if (!next) KeyboardService.hideIfAuto();
    }

    function toggleTabletMode() { root.setTabletMode(!root._tabletMode); }
    function setTouchEnabled(on) { ConfigService.set("touchEnabled", !!on); }
    function setMouseEmulation(on) { ConfigService.set("touchMouseEmulation", !!on); }
    function setTargetOutput(name) { ConfigService.set("touchMonitor", String(name ?? "").trim()); }

    function syncMango() {
        if (!root._shouldSync) return;
        root._lastSyncKey = "";
        syncDebounce.restart();
    }

    function _parseDetect(text) {
        const s = String(text ?? "").trim();
        root._probed = true;
        if (s === "") return;
        let d = null;
        try { d = JSON.parse(s); } catch (e) { return; }
        root._hasTouchscreen = !!d.hasTouchscreen;
        root._devices = Array.isArray(d.devices) ? d.devices.map(String) : [];
        root._hasAccelerometer = !!d.hasAccelerometer;
        root._isConvertible = !!d.isConvertible;
        root._detectedInternal = String(d.internalOutput ?? "").trim();
        root._hasMonitorSensor = !!d.hasMonitorSensor;
        root._hasWlrRandr = !!d.hasWlrRandr;
        root._hasWtype = !!d.hasWtype;
        root._hasYdotool = !!d.hasYdotool;
        if (root._shouldSync) syncDebounce.restart();
    }

    function _launchSync() {
        if (!root._shouldSync) return;
        if (syncProc.running) { root._syncRerun = true; return; }
        const key = root.syncKey;
        if (key === "" || key === root._lastSyncKey) return;
        root._pendingSyncKey = key;
        syncProc.command = [
            "bash", root._syncScript, "apply",
            root.enabled ? "1" : "0",
            root.mouseEmulation ? "1" : "0",
            root.targetOutput
        ];
        syncProc.running = true;
    }

    onSyncKeyChanged: {
        if (root._probed && root._shouldSync) syncDebounce.restart();
    }

    Connections {
        target: MangoService
        function onAvailableChanged() {
            if (MangoService.available) root.refresh();
        }
    }

    Process {
        id: detectProc
        command: ["bash", root._detectScript]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parseDetect(this.text) }
        onRunningChanged: {
            if (!detectProc.running && !root._probed) root._probed = true;
        }
    }

    Process {
        id: syncProc
        stderr: StdioCollector {
            onStreamFinished: {
                const err = String(this.text ?? "").trim();
                if (err !== "") console.warn("[TouchService]", err);
            }
        }
        onExited: code => {
            if (code === 0) {
                root._lastSyncKey = root._pendingSyncKey;
                root._synced = true;
            }
            if (root._syncRerun) {
                root._syncRerun = false;
                syncDebounce.restart();
            }
        }
    }

    Timer { id: syncDebounce; interval: 250; onTriggered: root._launchSync() }

    Component.onCompleted: root.refresh()
}
