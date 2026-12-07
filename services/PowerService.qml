pragma Singleton

import QtQuick
import Quickshell

// Session / power actions. Dry-run (logged only) unless ConfigService.options.livePower is true.
// Commands come from ConfigService.options.cmdLock / cmdSuspend / cmdLogout / cmdReboot / cmdShutdown.
Singleton {
    id: root

    readonly property bool live: ConfigService.options.livePower
    readonly property var actions: [
        { id: "lock", label: "Lock", icon: "lock", confirm: false },
        { id: "suspend", label: "Suspend", icon: "suspend", confirm: false },
        { id: "logout", label: "Log Out", icon: "logout", confirm: true },
        { id: "reboot", label: "Reboot", icon: "reboot", confirm: true },
        { id: "shutdown", label: "Shut Down", icon: "power", confirm: true }
    ]
    readonly property string lastAction: _lastAction    // id of the last action run ("" = none)

    property string _lastAction: ""

    function commandFor(id) {
        const o = ConfigService.options;
        switch (id) {
        case "lock": return o.cmdLock;
        case "suspend": return o.cmdSuspend;
        case "logout": return o.cmdLogout;
        case "reboot": return o.cmdReboot;
        case "shutdown": return o.cmdShutdown;
        default: return "";
        }
    }

    function run(id) {
        const cmd = String(root.commandFor(id) ?? "").trim();
        if (cmd === "") {
            console.warn("[PowerService] unknown action or empty command:", id);
            return;
        }
        root._lastAction = id;
        if (root.live)
            Quickshell.execDetached(["sh", "-c", cmd]);     // TODO: Replace command
        else
            console.info("[PowerService] dry-run:", cmd);
    }
}
