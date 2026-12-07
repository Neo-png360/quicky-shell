import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"
import "../../services/ConfigDefaults.js" as Defaults

// Optional features on/off. A feature is "on" while its id is in statusItems (badges) or in
// layoutLeft/Center/Right (islands); switching it back on restores its default position.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options
    readonly property var sections: ["layoutLeft", "layoutCenter", "layoutRight"]

    readonly property var badges: [
        { id: "cpu", label: "CPU usage", description: "" },
        { id: "ram", label: "RAM usage", description: "" },
        { id: "gpu", label: "GPU usage (NVIDIA)", description: "nvidia-smi; shows \"off\" while the GPU sleeps. Polling can keep the dGPU awake once it is in use." },
        { id: "clipboard", label: "Clipboard history", description: "RAM-only text and image history (wl-clipboard); wipes on reboot." },
        { id: "battery", label: "Battery", description: "Laptops only (UPower); hidden without a battery." },
        { id: "brightness", label: "Brightness", description: "Laptops only (brightnessctl); hidden on desktops without a backlight." },
        { id: "bluetooth", label: "Bluetooth", description: tab.bluetoothNote },
        { id: "network", label: "Network", description: "Wi-Fi (nmcli) and ethernet." },
        { id: "volume", label: "Volume & microphone", description: "Scroll it to show a volume meter under the window title." },
        { id: "layout", label: "Keyboard layout", description: "" },
        { id: "clock", label: "Clock & calendar", description: "" }
    ]
    readonly property var islands: [
        { id: "tags", label: "Workspace tags", description: "" },
        { id: "launcher", label: "App launcher", description: "Center island; type to search, Enter to launch." },
        { id: "window", label: "Active window title", description: "Also hosts the volume / brightness meter." },
        { id: "spotify", label: "Spotify controls", description: "" },
        { id: "power", label: "Power button", description: "Power menu with session actions and power profiles." }
    ]
    readonly property string bluetoothNote: !BluetoothService.available
        ? "No adapter found — needs bluez and a running bluetooth.service."
        : "Adapter found · " + (BluetoothService.enabled ? "on" : "off") + ". Right-click the badge to toggle power."

    spacing: Theme.menuSpacing

    // Insert `id` into `list` before the first entry that ranks after it. Returns a NEW array.
    function insertRanked(list, id, order) {
        const rank = x => order.indexOf(x) < 0 ? order.length : order.indexOf(x);
        const at = list.findIndex(x => rank(x) > rank(id));
        const next = list.slice();
        next.splice(at < 0 ? next.length : at, 0, id);
        return next;
    }

    function hasBadge(id) {
        return (tab.o.statusItems ?? []).indexOf(id) >= 0;
    }
    function setBadge(id, on) {
        const cur = tab.o.statusItems ?? [];
        if (on === tab.hasBadge(id))
            return;
        ConfigService.set("statusItems", on ? tab.insertRanked(cur, id, Object.keys(ModuleRegistry.statusBadges))
                                            : cur.filter(x => x !== id));
    }

    function hasIsland(id) {
        return tab.sections.some(s => (tab.o[s] ?? []).indexOf(id) >= 0);
    }
    function setIsland(id, on) {
        if (on === tab.hasIsland(id))
            return;
        if (!on) {
            for (const s of tab.sections) {
                if ((tab.o[s] ?? []).indexOf(id) >= 0)
                    ConfigService.set(s, tab.o[s].filter(x => x !== id));
            }
            return;
        }
        const s = tab.sections.find(k => Defaults.values[k].indexOf(id) >= 0) ?? "layoutRight";
        ConfigService.set(s, tab.insertRanked(tab.o[s] ?? [], id, Defaults.values[s]));
    }

    SectionHeader {
        text: "Status badges"
    }

    Repeater {
        model: tab.badges

        delegate: SwitchRow {
            required property var modelData
            label: modelData.label
            description: modelData.description
            checked: tab.hasBadge(modelData.id)
            onToggled: c => tab.setBadge(modelData.id, c)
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

    SectionHeader {
        text: "Islands"
        Layout.topMargin: Math.round(Theme.menuSpacing / 2)
    }

    Repeater {
        model: tab.islands

        delegate: SwitchRow {
            required property var modelData
            label: modelData.label
            description: modelData.description
            checked: tab.hasIsland(modelData.id)
            onToggled: c => tab.setIsland(modelData.id, c)
        }
    }

    StyledText {
        dim: true
        text: "The settings button always stays, so this menu can't be hidden."
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
        Layout.fillWidth: true
    }
}
