import QtQuick
import Quickshell
import Quickshell.Io

// Wired (ethernet) link state, polled every 3 s while `active`. Helper of NetworkService only.
// Two sources, either one counts as "connected":
//   1. the kernel: a physical, non-wireless interface in /sys/class/net whose operstate is "up"
//      (works even when the cable is handled by systemd-networkd/dhcpcd and NetworkManager
//       reports the device as "unmanaged", or while NM is still getting an address);
//   2. NetworkManager: an ethernet device in a "connected" state (gives the connection name).
Scope {
    id: root

    property bool active: false
    readonly property bool connected: _nmName !== "" || _link !== ""
    readonly property string connection: _nmName !== "" ? _nmName : _link   // "" = no wired link

    property string _nmName: ""
    property string _link: ""           // kernel interface name, e.g. "enp3s0"

    onActiveChanged: {
        if (!root.active)
            root._nmName = root._link = "";
    }

    function refresh() {
        if (!root.active)
            return;
        if (!sysProc.running)
            sysProc.running = true;
        if (!nmProc.running)
            nmProc.running = true;
    }

    // `nmcli -t` lines TYPE:STATE:CONNECTION, e.g. "ethernet:connected:Wired connection 1".
    // A ':' inside the name is escaped as '\:' — rejoin the rest, then unescape.
    function _parseNm(text) {
        let name = "";
        for (const line of String(text ?? "").split("\n")) {
            const f = line.replace(/\r$/, "").split(":");
            if (f[0] === "ethernet" && /^connected/.test(f[1] ?? "")) {
                name = f.slice(2).join(":").replace(/\\(.)/g, "$1") || "Ethernet";
                break;
            }
        }
        root._nmName = name;
    }

    function _parseSys(text) {
        const first = String(text ?? "").split("\n").map(s => s.trim()).find(s => s !== "");
        root._link = first ?? "";
    }

    // Physical (has /device), ethernet-type (type 1), not wireless, link up.
    Process {
        id: sysProc
        command: ["sh", "-c",
            "for i in /sys/class/net/*; do " +
            "[ -e \"$i/device\" ] || continue; " +
            "[ -d \"$i/wireless\" ] && continue; [ -e \"$i/phy80211\" ] && continue; " +
            "[ \"$(cat \"$i/type\" 2>/dev/null)\" = 1 ] || continue; " +
            "[ \"$(cat \"$i/operstate\" 2>/dev/null)\" = up ] && echo \"${i##*/}\"; " +
            "done; exit 0"]
        stdout: StdioCollector { onStreamFinished: root._parseSys(this.text) }
    }

    // Missing nmcli simply yields no output (sysfs still works).
    Process {
        id: nmProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parseNm(this.text) }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.active
        onTriggered: root.refresh()
    }
}
