import QtQuick
import Quickshell
import Quickshell.Io

// Wired (ethernet) link state from NetworkManager, polled every 5 s while `active`.
// Helper of NetworkService only (non-visual Scope).
Scope {
    id: root

    property bool active: false
    readonly property bool connected: _connection !== ""
    readonly property string connection: _connection      // NM connection name, "" = no wired link

    property string _connection: ""

    onActiveChanged: {
        if (!root.active)
            root._connection = "";
    }

    function refresh() {
        if (root.active && !proc.running)
            proc.running = true;
    }

    // `nmcli -t` lines TYPE:STATE:CONNECTION, e.g. "ethernet:connected:Wired connection 1".
    // A ':' inside the name is escaped as '\:' — rejoin the rest, then unescape.
    function _parse(text) {
        let name = "";
        for (const line of String(text ?? "").split("\n")) {
            const f = line.replace(/\r$/, "").split(":");
            if (f[0] === "ethernet" && /^connected/.test(f[1] ?? "")) {
                name = f.slice(2).join(":").replace(/\\(.)/g, "$1") || "Ethernet";
                break;
            }
        }
        root._connection = name;
    }

    Process {
        id: proc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parse(this.text) }
    }

    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.active
        onTriggered: root.refresh()
    }
}
