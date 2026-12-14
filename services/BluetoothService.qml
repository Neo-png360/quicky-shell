pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth via BlueZ over DBus (Quickshell.Bluetooth).
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null && adapter !== undefined
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool blocked: available && adapter.state === BluetoothAdapterState.Blocked
    readonly property bool discovering: adapter?.discovering ?? false

    readonly property var devices: {
        if (!root.enabled) return [];
        const all = root.adapter?.devices?.values ?? [];
        const named = d => d.name && d.name.replace(/-/g, ":").toUpperCase() !== String(d.address).toUpperCase();
        return all.filter(d => d && (d.paired || d.connected || named(d)))
                  .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                                  || String(a.name).localeCompare(String(b.name)));
    }
    readonly property var connectedDevices: devices.filter(d => d.connected)
    readonly property bool connected: connectedDevices.length > 0
    readonly property string connectedName: connected ? connectedDevices[0].name : ""

    property var _pending: null
    property int _menuOpenCount: 0

    onEnabledChanged: {
        if (root.enabled && root._menuOpenCount > 0)
            root.scan();
        else if (!root.enabled)
            root.stopScan();
    }

    function setMenuOpen(open) {
        const prev = root._menuOpenCount;
        root._menuOpenCount = Math.max(0, prev + (open ? 1 : -1));
        if (prev === 0 && root._menuOpenCount > 0)
            root.scan();
        else if (prev > 0 && root._menuOpenCount === 0)
            root.stopScan();
    }

    function setEnabled(b) {
        if (!root.available) return;
        if (!b) root.stopScan();
        root.adapter.enabled = !!b;
    }
    function toggle() { root.setEnabled(!root.enabled); }

    function scan() {
        if (!root.available || !root.enabled) return;
        root.adapter.discovering = true;
        scanTimer.restart();
    }
    function stopScan() {
        scanTimer.stop();
        if (root.available && root.adapter.discovering)
            root.adapter.discovering = false;
    }

    function toggleDevice(d) {
        if (!d || d.pairing) return;
        if (d.connected) {
            d.disconnect();
        } else if (d.paired) {
            d.connect();
        } else {
            root._pending = d;
            pairTimeout.restart();
            d.pair();
        }
    }

    function stateText(d) {
        if (!d) return "";
        if (d.pairing) return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…";
        if (d.connected)
            return d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "Connected";
        return d.paired ? "Paired" : "";
    }

    Connections {
        target: root._pending
        ignoreUnknownSignals: true
        function onPairedChanged() {
            const d = root._pending;
            if (!d || !d.paired) return;
            root._pending = null;
            pairTimeout.stop();
            d.trusted = true;
            d.connect();
        }
    }

    Timer { id: pairTimeout; interval: 35000; onTriggered: root._pending = null }
    Timer { id: scanTimer; interval: 20000; onTriggered: root.stopScan() }
}
