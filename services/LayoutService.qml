pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard layouts. Labels come from ConfigService.options.keyboardLayouts ([{label, xkb}]).
// Placeholder index unless liveLayout is true AND MangoService is connected: then the current
// layout comes from MangoWM and switching goes through `mmsg dispatch`.
//
// mango 0.19.9 source (src/dispatch/bind.c): `switch_keyboard_layout,<n>` is 1-BASED
// (n = 1 → first entry of xkb_rules_layout); 0 / out of range = cycle to the next layout.
// (The online docs say 0-based — that is wrong for 0.19.9.)
// A switch is pushed to `mmsg watch keyboardlayout` ({"layout": "<XKB name>"}) but not
// necessarily to `watch all-monitors`, so this service watches that stream itself.
Singleton {
    id: root

    readonly property bool live: ConfigService.options.liveLayout
    readonly property var layouts: root._normalize(ConfigService.options.keyboardLayouts)
    readonly property bool fromMango: live && MangoService.available && ConfigService.statusBadgeShown("layout")
    // XKB name MangoWM reports right now, e.g. "Romanian" ("" when unknown).
    readonly property string reportedLayout: _reported !== "" ? _reported : MangoService.keyboardLayout

    readonly property int currentIndex: {
        if (fromMango)
            return root._match(reportedLayout);
        return layouts.length > 0 ? Math.max(0, Math.min(_index, layouts.length - 1)) : -1;
    }

    readonly property string currentLabel: {
        const label = layouts[currentIndex]?.label ?? "";
        if (label !== "")
            return label;
        const xkb = String(reportedLayout ?? "").trim();
        return fromMango && xkb !== "" ? xkb.slice(0, 3).toUpperCase() : "?";
    }

    property int _index: 0              // dummy / fallback selection
    property string _reported: ""       // latest name from `mmsg watch keyboardlayout`

    function switchTo(index) {
        const i = Math.round(Number(index));
        if (!(i >= 0 && i < root.layouts.length))
            return;
        root._index = i;
        if (root.fromMango)
            MangoService.dispatch("switch_keyboard_layout," + (i + 1));   // 1-based, see header
    }

    function next() {
        const n = root.layouts.length;
        if (n === 0)
            return;
        if (root.fromMango && root.currentIndex < 0)
            MangoService.dispatch("switch_keyboard_layout,0");             // 0 = cycle
        else
            root.switchTo((root.currentIndex + 1) % n);
    }

    // Config arrays may arrive as list wrappers: copy into plain {label, xkb} objects.
    function _normalize(list) {
        const out = [];
        const n = list?.length ?? 0;
        for (let i = 0; i < n; i++) {
            const e = list[i];
            if (e)
                out.push({ label: String(e.label ?? ""), xkb: String(e.xkb ?? "") });
        }
        return out;
    }

    // Case-insensitive exact match on the XKB name first, then a prefix match either way.
    function _match(name) {
        const k = String(name ?? "").trim().toLowerCase();
        if (k === "")
            return -1;
        const names = root.layouts.map(l => l.xkb.trim().toLowerCase());
        const exact = names.indexOf(k);
        if (exact >= 0)
            return exact;
        return names.findIndex(x => x !== "" && (k.startsWith(x) || x.startsWith(k)));
    }

    function _onLayoutLine(line) {
        try {
            const data = JSON.parse(String(line ?? "").trim());
            if (typeof data?.layout === "string")
                root._reported = data.layout;
        } catch (e) {
            // ignore partial / non-JSON lines
        }
    }

    onFromMangoChanged: {
        root._reported = "";
        kbWatch.running = root.fromMango;
    }
    Component.onCompleted: kbWatch.running = root.fromMango

    // Pushes {"layout": "<name>"} once on start and again on every layout switch.
    Process {
        id: kbWatch
        command: ["mmsg", "watch", "keyboardlayout"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => root._onLayoutLine(data)
        }
        onRunningChanged: {
            if (kbWatch.running)
                return;
            root._reported = "";            // fall back to the all-monitors snapshot
            if (root.fromMango)
                kbRestart.restart();
        }
    }

    Timer {
        id: kbRestart
        interval: 5000
        onTriggered: {
            if (root.fromMango && !kbWatch.running)
                kbWatch.running = true;
        }
    }
}
