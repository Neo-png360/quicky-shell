pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Laptop power profiles from power-profiles-daemon, via `powerprofilesctl`.
// `available` stays false (and the UI hides + polling stops) when the daemon/CLI isn't active.
Singleton {
    id: root

    readonly property bool available: _profiles.length > 0
    readonly property string profile: _profile          // "power-saver" | "balanced" | "performance"
    readonly property var profiles: _profiles           // supported ids, low → high power
    readonly property string degraded: _degraded        // why performance is limited, "" if not
    readonly property var labels: ({
        "power-saver": "Power Saver",
        "balanced": "Balanced",
        "performance": "Performance"
    })
    readonly property var shortLabels: ({
        "power-saver": "Saver",
        "balanced": "Balanced",
        "performance": "Performance"
    })

    readonly property var _order: ["power-saver", "balanced", "performance"]
    property var _profiles: []
    property string _profile: ""
    property string _degraded: ""
    property bool _missing: false                       // powerprofilesctl could not be started
    property int _menuOpenCount: 0

    function setMenuOpen(open) {
        const prev = root._menuOpenCount;
        root._menuOpenCount = Math.max(0, prev + (open ? 1 : -1));
        if (prev === 0 && root._menuOpenCount > 0)
            root.refresh();
    }

    function set(id) {
        if (root._profiles.indexOf(id) < 0 || id === root._profile)
            return;
        root._profile = id;                             // optimistic
        Quickshell.execDetached(["powerprofilesctl", "set", id]);
        settle.restart();
    }

    // Step to the next supported profile (wraps around).
    function cycle() {
        const n = root._profiles.length;
        if (n > 0)
            root.set(root._profiles[(root._profiles.indexOf(root._profile) + 1) % n]);
    }

    function refresh() {
        if (!root._missing && !listProc.running)
            listProc.running = true;
    }

    // `powerprofilesctl list` output:
    //   * balanced:            <- "*" marks the active profile
    //       Degraded:  yes (lap-detected)
    function _parse(text) {
        const found = [];
        let active = "", degraded = "", current = "";
        for (const line of String(text ?? "").split("\n")) {
            const head = /^(\*)?\s*([a-z][a-z-]*):\s*$/.exec(line);
            if (head) {
                current = head[2];
                found.push(current);
                if (head[1] === "*")
                    active = current;
                continue;
            }
            const deg = /^\s*Degraded:\s*yes\s*\(?([^)]*)\)?/i.exec(line);
            if (deg && current === "performance")
                degraded = deg[1].trim() || "yes";
        }
        const next = root._order.filter(p => found.indexOf(p) >= 0);
        if (next.join(",") !== root._profiles.join(","))
            root._profiles = next;
        if (active !== "" && !settle.running)
            root._profile = active;
        root._degraded = degraded;
    }

    Process {
        id: listProc
        property bool began: false
        command: ["powerprofilesctl", "list"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parse(this.text) }
        onStarted: listProc.began = true
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root._profiles = [];
                root._profile = "";
                root._degraded = "";
            }
        }
        onRunningChanged: {
            if (listProc.running)
                return;
            if (!listProc.began) {
                root._missing = true;
                console.warn("[PowerProfileService] powerprofilesctl not found; power profiles hidden");
            }
            listProc.began = false;
        }
    }

    // Re-read shortly after a change (lets the daemon apply it).
    Timer {
        id: settle
        interval: 700
        onTriggered: root.refresh()
    }

    // Probe once on first use; only poll while PowerMenu or BatteryMenu is open.
    Component.onCompleted: root.refresh()

    Timer {
        interval: 15000
        repeat: true
        running: root._menuOpenCount > 0 && root.available && !root._missing
        onTriggered: root.refresh()
    }
}
