pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth through BlueZ over DBus (Quickshell.Bluetooth, no CLI tools).
// `available` is false when BlueZ (bluetooth.service) isn't running or there is no
// adapter; the UI then shows an "off" state — never fake devices.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null && adapter !== undefined
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool blocked: available && adapter.state === BluetoothAdapterState.Blocked
    readonly property bool discovering: adapter?.discovering ?? false

    // Connected first, then paired, then by name. Unpaired devices that only expose a
    // MAC address (no name) are hidden to keep the list readable.
    readonly property var devices: {
        if (!root.enabled)
            return [];
        const all = root.adapter?.devices?.values ?? [];
        const named = d => d.name && d.name.replace(/-/g, ":").toUpperCase() !== String(d.address).toUpperCase();
        return all.filter(d => d.paired || d.connected || named(d))
                  .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                                  || String(a.name).localeCompare(String(b.name)));
    }
    readonly property var connectedDevices: devices.filter(d => d.connected)
    readonly property bool connected: connectedDevices.length > 0
    readonly property string connectedName: connected ? connectedDevices[0].name : ""

    property var _pending: null                 // device being paired → connect when paired

    function setEnabled(b) {
        if (!root.available)
            return;
        if (!b)
            root.stopScan();
        root.adapter.enabled = !!b;
    }
    function toggle() { root.setEnabled(!root.enabled); }

    // Discover new devices for 20 s (stopped early when the menu closes).
    function scan() {
        if (!root.available || !root.enabled)
            return;
        root.adapter.discovering = true;
        scanTimer.restart();
    }
    function stopScan() {
        scanTimer.stop();
        if (root.available && root.adapter.discovering)
            root.adapter.discovering = false;
    }

    // Click on a device: disconnect / connect / pair (+ trust, then auto-connect).
    function toggleDevice(d) {
        if (!d || d.pairing)
            return;
        if (d.connected) {
            d.disconnect();
        } else if (d.paired) {
            d.connect();
        } else {
            d.trusted = true;
            root._pending = d;
            d.pair();
        }
    }
    function forget(d) {
        if (d)
            d.forget();
    }

    function stateText(d) {
        if (!d)
            return "";
        if (d.pairing)
            return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.connected)
            return d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "Connected";
        return d.paired ? "Paired" : "";
    }

    Connections {
        target: root._pending
        ignoreUnknownSignals: true
        function onPairedChanged() {
            const d = root._pending;
            root._pending = null;
            if (d && d.paired)
                d.connect();
        }
    }

    Timer {
        id: scanTimer
        interval: 20000
        onTriggered: root.stopScan()
    }
}
