pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Laptop power profiles via TLP (`tlpctl` / `tlp-pd`) with fallback to `powerprofilesctl`
// (`power-profiles-daemon`). `available` stays false (UI hides + polling stops) when absent.
Singleton {
    id: root

    readonly property bool available: _profiles.length > 0
    readonly property string profile: _profile          // "power-saver" | "balanced" | "performance"
    readonly property var profiles: _profiles           // supported ids, low → high power
    readonly property string degraded: _degraded        // why performance is limited, "" if not
    readonly property string backend: _ctl === "tlpctl" ? "TLP"
                                    : _ctl === "powerprofilesctl" ? "PPD" : ""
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
    property string _ctl: ""                            // "tlpctl" | "powerprofilesctl"
    property bool _missing: false                       // neither tlpctl nor powerprofilesctl found
    property int _menuOpenCount: 0

    function setMenuOpen(open) {
        const prev = root._menuOpenCount;
        root._menuOpenCount = Math.max(0, prev + (open ? 1 : -1));
        if (prev === 0 && root._menuOpenCount > 0)
            root.refresh();
    }

    function set(id) {
        if (root._ctl === "" || root._profiles.indexOf(id) < 0 || id === root._profile)
            return;
        root._profile = id;                             // optimistic
        Quickshell.execDetached([root._ctl, "set", id]);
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

    // Parses both `tlpctl list` and `powerprofilesctl list`:
    //   * balanced:  (or `* balanced` / `  balanced`)
    //       Degraded:  yes (lap-detected)
    function _parse(text) {
        const lines = String(text ?? "").split("\n");
        const found = [];
        let active = "", degraded = "", current = "";
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (line === "MISSING") {
                root._missing = true;
                root._ctl = "";
                root._profiles = [];
                root._profile = "";
                root._degraded = "";
                return;
            }
            if (line.startsWith("BACKEND=")) {
                root._ctl = line.slice(8).trim();
                continue;
            }
            const head = /^\s*(\*)?\s*(power-saver|balanced|performance)\b:?/i.exec(line);
            if (head) {
                current = head[2].toLowerCase();
                if (found.indexOf(current) < 0)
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
        command: ["sh", "-c",
            "if command -v tlpctl >/dev/null 2>&1; then echo BACKEND=tlpctl; exec tlpctl list; " +
            "elif command -v powerprofilesctl >/dev/null 2>&1; then echo BACKEND=powerprofilesctl; exec powerprofilesctl list; " +
            "else echo MISSING; fi"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root._parse(this.text) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root._profiles = [];
                root._profile = "";
                root._degraded = "";
            }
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
