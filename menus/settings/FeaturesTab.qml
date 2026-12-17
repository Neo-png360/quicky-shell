import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"
import "../../services/ConfigDefaults.js" as Defaults

// Optional features on/off in 4 category cards. A feature is "on" while its id is in
// statusItems (badges) or layoutLeft/Center/Right (islands); toggling back on restores order.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options
    readonly property var sections: ["layoutLeft", "layoutCenter", "layoutRight"]

    readonly property var monitorBadges: [
        { id: "cpu", label: "CPU usage", description: "" },
        { id: "ram", label: "RAM usage", description: "" },
        { id: "gpu", label: "GPU usage", description: "NVIDIA (nvidia-smi) & AMD iGPU/dGPU (amdgpu sysfs); shows \"off\" while sleeping without waking a dGPU." }
    ]
    readonly property var badges: [
        { id: "clipboard", label: "Clipboard history", description: "Bar icon; Super+V opens centered when hidden." },
        { id: "bluetooth", label: "Bluetooth", description: "" },
        { id: "network", label: "Network", description: "Wi-Fi (nmcli / iwctl) and ethernet." },
        { id: "volume", label: "Volume & microphone", description: "Scroll it to adjust volume with the bar OSD." },
        { id: "layout", label: "Keyboard layout", description: "" },
        { id: "clock", label: "Clock & calendar", description: "" }
    ]
    readonly property var laptopBadges: [
        { id: "battery", label: "Battery", description: "UPower; hidden automatically without a battery." },
        { id: "brightness", label: "Brightness", description: "brightnessctl; hidden automatically on desktops without a backlight." }
    ]
    readonly property var islands: [
        { id: "tags", label: "Workspace tags", description: "" },
        { id: "tray", label: "System tray", description: "Background app icons next to workspace tags (auto-hides when empty)." },
        { id: "launcher", label: "App launcher", description: "Bar icon; Super+D opens centered when hidden." },
        { id: "window", label: "Active window title", description: "Shows the focused window title." },
        { id: "spotify", label: "Spotify controls", description: "" },
        { id: "monitor", label: "System monitor island", description: "Separate island for CPU / RAM / GPU badges." },
        { id: "status", label: "Status badges island", description: "Hosts clock, volume, network, Bluetooth and laptop badges." },
        { id: "powerProfile", label: "Power profile island", description: "" },
        { id: "notifications", label: "Notification history", description: "Bar bell button with notification history and Do Not Disturb (right-click toggles DND)." }
    ]
    readonly property string bluetoothNote: !BluetoothService.available
        ? "No adapter found — needs bluez and a running bluetooth.service."
        : "Adapter found · " + (BluetoothService.enabled ? "on" : "off") + ". Right-click the badge to toggle power."
    readonly property string powerProfileNote: !PowerProfileService.available
        ? "No backend found — needs tlp-pd or power-profiles-daemon (auto-hides when unavailable)."
        : "Switch Power Efficient / Balanced / Performance (" + PowerProfileService.backend + "). Right-click or scroll to cycle."

    spacing: Theme.menuSpacing

    // Insert `id` into `list` before the first entry that ranks after it. Returns a NEW array.
    function insertRanked(list, id, order) {
        const rank = x => order.indexOf(x) < 0 ? order.length : order.indexOf(x);
        const at = list.findIndex(x => rank(x) > rank(id));
        const next = list.slice();
        next.splice(at < 0 ? next.length : at, 0, id);
        return next;
    }

    function hasMonitor(id) {
        return tab.hasIsland("monitor") && (tab.o.monitorItems ?? []).indexOf(id) >= 0;
    }
    function setMonitor(id, on) {
        if (on && !tab.hasIsland("monitor")) {
            tab.setIsland("monitor", true);
            ConfigService.set("monitorItems", [id]);
            return;
        }
        const cur = tab.o.monitorItems ?? [];
        if (on === (cur.indexOf(id) >= 0)) return;
        const next = on ? tab.insertRanked(cur, id, Object.keys(ModuleRegistry.monitorBadges))
                        : cur.filter(x => x !== id);
        ConfigService.set("monitorItems", next);
        if (next.length === 0)
            tab.setIsland("monitor", false);
    }

    function hasBadge(id) { return ConfigService.statusBadgeShown(id); }
    function setBadge(id, on) {
        const cur = tab.o.statusItems ?? [];
        if (on && !tab.hasIsland("status")) {
            tab.setIsland("status", true);
            if (cur.indexOf(id) < 0)
                ConfigService.set("statusItems", tab.insertRanked(cur, id, Object.keys(ModuleRegistry.statusBadges)));
            return;
        }
        if (on === (cur.indexOf(id) >= 0)) return;
        ConfigService.set("statusItems", on ? tab.insertRanked(cur, id, Object.keys(ModuleRegistry.statusBadges))
                                            : cur.filter(x => x !== id));
    }

    function hasIsland(id) { return tab.sections.some(s => (tab.o[s] ?? []).indexOf(id) >= 0); }
    function setIsland(id, on) {
        if (on === tab.hasIsland(id)) return;
        if (!on) {
            for (const s of tab.sections)
                if ((tab.o[s] ?? []).indexOf(id) >= 0) ConfigService.set(s, tab.o[s].filter(x => x !== id));
            return;
        }
        const s = tab.sections.find(k => Defaults.values[k].indexOf(id) >= 0) ?? "layoutRight";
        ConfigService.set(s, tab.insertRanked(tab.o[s] ?? [], id, Defaults.values[s]));
        if (id === "monitor" && (tab.o.monitorItems ?? []).length === 0)
            ConfigService.set("monitorItems", Defaults.values.monitorItems.slice());
    }

    MenuCard {
        SectionHeader { text: "Island Style" }

        SwitchRow {
            label: "Connect island features"
            description: "Merge badges inside multi-item islands into one continuous pill."
            checked: tab.o.connectIslandItems
            onToggled: c => ConfigService.set("connectIslandItems", c)
        }
    }

    MenuCard {
        SectionHeader { text: "Monitoring island" }

        Repeater {
            model: tab.monitorBadges
            delegate: SwitchRow {
                required property var modelData
                label: modelData.label
                description: modelData.description
                checked: tab.hasMonitor(modelData.id)
                onToggled: c => tab.setMonitor(modelData.id, c)
            }
        }

        SliderRow {
            label: "CPU / RAM / GPU refresh"
            from: 1000
            to: 10000
            stepSize: 500
            formatter: v => (v / 1000).toFixed(1) + " s"
            value: tab.o.statsInterval
            onMoved: v => ConfigService.set("statsInterval", Math.round(v))
        }
    }

    MenuCard {
        SectionHeader { text: "Status badges" }

        Repeater {
            model: tab.badges
            delegate: SwitchRow {
                required property var modelData
                label: modelData.label
                description: modelData.id === "bluetooth" ? tab.bluetoothNote : modelData.description
                checked: tab.hasBadge(modelData.id)
                onToggled: c => tab.setBadge(modelData.id, c)
            }
        }
    }

    MenuCard {
        SectionHeader { text: "Laptop features" }

        Repeater {
            model: tab.laptopBadges
            delegate: SwitchRow {
                required property var modelData
                label: modelData.label
                description: modelData.description
                checked: tab.hasBadge(modelData.id)
                onToggled: c => tab.setBadge(modelData.id, c)
            }
        }
    }

    MenuCard {
        SectionHeader { text: "Islands" }

        Repeater {
            model: tab.islands
            delegate: SwitchRow {
                required property var modelData
                label: modelData.label
                description: modelData.id === "powerProfile" ? tab.powerProfileNote : modelData.description
                checked: tab.hasIsland(modelData.id)
                onToggled: c => tab.setIsland(modelData.id, c)
            }
        }

        StyledText {
            dim: true
            text: "Settings and USB auto-mount always stay enabled (the USB icon appears next to the clock whenever a USB drive is plugged in)."
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }
}
