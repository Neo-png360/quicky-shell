pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Laptop battery via UPower (DBus, needs the `upower` daemon). `available` is false on
// desktops / without UPower — the battery badge then hides.
Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: !!device && device.ready && device.isLaptopBattery && device.isPresent

    // energy / capacity is unambiguous; `percentage` is only the fallback (0..1 or 0..100).
    readonly property real percent: {
        if (!available)
            return 0;
        if (device.energyCapacity > 0)
            return Math.max(0, Math.min(100, device.energy / device.energyCapacity * 100));
        const p = Number(device.percentage) || 0;
        return p <= 1 ? p * 100 : p;
    }
    readonly property bool charging: available && (device.state === UPowerDeviceState.Charging
                                                    || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: available && device.state === UPowerDeviceState.FullyCharged
    readonly property bool onBattery: UPower.onBattery
    readonly property bool low: available && !charging && percent <= 15
    readonly property real watts: available ? Math.abs(device.changeRate) : 0
    readonly property real health: available && device.healthSupported ? device.healthPercentage : -1

    readonly property string icon: charging || full ? "battery-charging"
                                 : percent >= 60 ? "battery-full"
                                 : percent >= 25 ? "battery-half" : "battery-low"

    readonly property string stateText: !available ? "No battery"
        : full ? "Fully charged"
        : charging ? "Charging"
        : root.onBattery ? "On battery" : "Plugged in"

    // "1 h 25 min left" / "40 min until full" / "" when unknown.
    readonly property string timeText: {
        if (!available)
            return "";
        const secs = charging ? device.timeToFull : device.timeToEmpty;
        if (!(secs > 0))
            return "";
        const h = Math.floor(secs / 3600), m = Math.round((secs % 3600) / 60);
        return (h > 0 ? h + " h " : "") + m + " min" + (charging ? " until full" : " left");
    }
}
