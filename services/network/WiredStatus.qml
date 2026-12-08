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
    property bool useNm: true           // query nmcli for friendly connection name when true
    property bool detailActive: false   // true while NetworkMenu is open
    readonly property bool connected: _nmName !== "" || _link !== ""
    readonly property string connection: _nmName !== "" ? _nmName : _link   // "" = no wired link

    property string _nmName: ""
    property string _link: ""           // kernel interface name, e.g. "enp3s0"
    property bool _nmMissing: false
    property bool _nmSynced: false

    onActiveChanged: {
        if (root.active) {
            root._nmMissing = false;
            root._nmSynced = false;
        } else {
            root._nmName = root._link = "";
        }
    }
    onUseNmChanged: {
        if (root.useNm) {
            root._nmMissing = false;
            root._nmSynced = false;
            if (root.active) root._refreshNm();
        } else {
            root._nmName = "";
        }
    }
    onDetailActiveChanged: if (root.detailActive && root.active) root._refreshNm()

    function refresh() {
        if (!root.active)
            return;
        if (root._link !== "")
            linkFile.reload();
        else if (!sysProc.running)
            sysProc.running = true;
        if (root.detailActive || !root._nmSynced)
            root._refreshNm();
    }

    function _onLinkDown() {
        if (root._link === "")
            return;
        root._link = "";
        root._refreshNm();
        if (root.active && !sysProc.running)
            sysProc.running = true;
    }

    function _refreshNm() {
        if (root.active && root.useNm && !root._nmMissing && !nmProc.running)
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
        root._nmSynced = true;
    }

    function _parseSys(text) {
        const first = String(text ?? "").split("\n").map(s => s.trim()).find(s => s !== "") ?? "";
        const changed = first !== root._link;
        root._link = first;
        if (changed)
            root._refreshNm();
    }

    // In-process operstate check while a wired interface is up (zero subprocess forks at rest).
    FileView {
        id: linkFile
        path: root.active && root._link !== "" ? "/sys/class/net/" + root._link + "/operstate" : ""
        printErrors: false
        onLoaded: {
            if (String(linkFile.text() ?? "").trim() !== "up")
                root._onLinkDown();
        }
        onLoadFailed: if (linkFile.path !== "") root._onLinkDown()
    }

    // Physical (has /device), ethernet-type (type 1), not wireless, link up. Uses shell `read`
    // builtins so no `cat` subprocesses are forked per interface.
    Process {
        id: sysProc
        command: ["sh", "-c",
            "for i in /sys/class/net/*; do " +
            "[ -e \"$i/device\" ] || continue; " +
            "[ -d \"$i/wireless\" ] && continue; [ -e \"$i/phy80211\" ] && continue; " +
            "read -r t < \"$i/type\" 2>/dev/null && [ \"$t\" = 1 ] || continue; " +
            "read -r s < \"$i/operstate\" 2>/dev/null && [ \"$s\" = up ] && echo \"${i##*/}\"; " +
            "done; exit 0"]
        stdout: StdioCollector { onStreamFinished: root._parseSys(this.text) }
    }

    // Missing nmcli simply yields no output (sysfs still works); stop retrying if binary is absent.
    Process {
        id: nmProc
        property bool began: false
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        environment: ({ LC_ALL: "C.UTF-8" })
        stdout: StdioCollector { onStreamFinished: root._parseNm(this.text) }
        onStarted: nmProc.began = true
        onRunningChanged: {
            if (nmProc.running)
                return;
            if (!nmProc.began)
                root._nmMissing = true;
            nmProc.began = false;
        }
    }

    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.active
        onTriggered: root.refresh()
    }
}
