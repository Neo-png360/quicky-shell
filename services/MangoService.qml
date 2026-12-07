pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// MangoWM state from `mmsg watch all-monitors` (one full JSON snapshot per line).
// Per-monitor tags, focused client and keyboard layout; dispatches compositor commands.
// While mmsg is unavailable the tag helpers return local fallback data so the UI keeps working.
Singleton {
    id: root

    readonly property bool available: _available
    readonly property var monitors: _monitors
    readonly property string focusedMonitor: _focusedMonitor
    readonly property string keyboardLayout: _keyboardLayout

    property bool _available: false
    property var _monitors: ({})
    property string _focusedMonitor: ""
    property string _keyboardLayout: ""
    property int _fallbackActive: 1        // active tag shown while mmsg is unavailable
    property string _lastLine: ""
    property int _backoff: 3000            // restart delay (ms), doubles up to 30 s
    property bool _warnedStop: false
    property bool _warnedParse: false
    property bool _blurApplied: false      // we turned blur_layer on via setoption

    // Own-property lookup (never returns Object.prototype members). Reads `monitors` => reactive.
    function _monitor(name) {
        const m = root.monitors;
        return (name && Object.prototype.hasOwnProperty.call(m, name)) ? m[name] : null;
    }

    function _tagCount() {
        const raw = Math.round(Number(ConfigService.options.tagCount));
        return Math.max(1, Math.min(9, isNaN(raw) ? 9 : raw));     // bar shows at most 9 tags
    }

    function tagsForMonitor(screenName) {
        const count = root._tagCount();
        const mon = root.available ? root._monitor(screenName) : null;
        const fallback = Math.max(1, Math.min(count, root._fallbackActive));
        const out = [];
        for (let i = 1; i <= count; i++) {
            const t = mon ? (mon.tagsByIndex[i] ?? null) : null;
            const exists = mon ? i <= mon.tagNum : true;
            const active = mon ? exists && (!!t?.active || mon.activeTags.indexOf(i) >= 0) : i === fallback;
            const urgent = exists && !!t?.urgent;
            const clients = exists ? (t?.clients ?? 0) : 0;
            const occupied = clients > 0;
            const state = urgent && !active ? "urgent" : active ? "active" : occupied ? "occupied" : "empty";
            const label = i <= 10 ? String(i % 10) : String(i);
            out.push({ index: i, label, state, active, urgent, occupied, clients, exists });
        }
        return out;
    }

    function activeTitleForMonitor(screenName) { return root._monitor(screenName)?.title ?? ""; }
    function activeAppIdForMonitor(screenName) { return root._monitor(screenName)?.appId ?? ""; }

    function switchTag(screenName, tagIndex) {
        const n = Math.round(Number(tagIndex));
        const mon = root.available ? root._monitor(screenName) : null;
        if (!(n >= 1 && n <= root._tagCount() && (!mon || n <= mon.tagNum))) return;
        if (!mon) root._fallbackActive = n;      // keeps the fallback UI reactive
        root.dispatch(!screenName || screenName === root.focusedMonitor
            ? "view," + n + ",0"
            : "viewcrossmon," + n + ",^" + root._escapeRegex(screenName) + "$");
    }

    function dispatch(command) {
        const cmd = String(command ?? "").trim();
        if (cmd === "") return;
        if (root.available) Quickshell.execDetached(["mmsg", "dispatch", cmd]);
        else console.info("[MangoService] dry-run (mmsg unavailable): mmsg dispatch", cmd);
    }

    function setOption(key, value) { root.dispatch("setoption," + key + "," + value); }
    function _escapeRegex(s) { return String(s).replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); }
    function _warnParse(msg) { if (!root._warnedParse) console.warn("[MangoService]", msg); root._warnedParse = true; }

    function _handleLine(line) {
        const s = String(line ?? "").trim();
        if (s === "" || s === root._lastLine)
            return;                         // mmsg repeats identical snapshots
        root._lastLine = s;
        let data = null;
        try {
            data = JSON.parse(s);
        } catch (e) {
            root._warnParse("unparsable mmsg line: " + s.slice(0, 120));
            return;
        }
        if (data?.error !== undefined)
            root._warnParse("mmsg error: " + data.error);
        else if (Array.isArray(data?.monitors))
            root._applySnapshot(data.monitors);
    }

    function _applySnapshot(list) {
        const map = {};
        let focused = "";
        for (const m of list) {
            if (typeof m?.name !== "string" || m.name === "")
                continue;
            const rawTags = Array.isArray(m.tags) ? m.tags : [];
            const tagsByIndex = {};
            for (const t of rawTags) {
                const idx = Number(t?.index ?? 0);
                if (idx > 0)
                    tagsByIndex[idx] = { index: idx, active: !!t?.is_active, urgent: !!t?.is_urgent,
                                         clients: Math.max(0, Number(t?.client_count ?? 0) || 0) };
            }
            const client = m.active_client ?? {};     // its fields are null when nothing is focused
            map[m.name] = {
                name: m.name, active: !!m.active,
                tagNum: Number(m.tag_num ?? rawTags.length) || rawTags.length,
                activeTags: Array.isArray(m.active_tags) ? m.active_tags.map(Number) : [],
                tagsByIndex: tagsByIndex, title: String(client.title ?? ""), appId: String(client.appid ?? ""),
                keyboardLayout: String(m.keyboardlayout ?? "")
            };
            if (m.active && focused === "")
                focused = m.name;
        }
        const names = Object.keys(map);
        if (focused === "")
            focused = names.indexOf(root._focusedMonitor) >= 0 ? root._focusedMonitor : (names[0] ?? "");
        root._monitors = map;
        root._focusedMonitor = focused;
        root._keyboardLayout = map[focused]?.keyboardLayout ?? "";
        root._backoff = 3000;
        root._warnedStop = false;
        root._available = true;             // last, so change handlers see a complete state
    }

    function _onWatcherStopped() {
        const last = Number(root._monitor(root._focusedMonitor)?.activeTags?.[0] ?? 0);
        if (last >= 1)
            root._fallbackActive = last;
        root._available = false;
        root._monitors = {};
        root._focusedMonitor = root._keyboardLayout = root._lastLine = "";
        if (!root._warnedStop) {
            const hint = Quickshell.env("MANGO_INSTANCE_SIGNATURE") ? "" : " (MANGO_INSTANCE_SIGNATURE is unset)";
            console.warn("[MangoService] `mmsg watch all-monitors` stopped" + hint
                         + "; using fallback tags, retrying with backoff (max 30 s)");
        }
        root._warnedStop = true;            // one warning per outage, not one per retry
        restartTimer.interval = root._backoff;
        restartTimer.restart();
        root._backoff = Math.min(30000, root._backoff * 2);
    }

    // Mirror the frosted setting into MangoWM's layer blur when blurViaMango is enabled.
    function _syncBlur() {
        if (!root.available)
            return;
        const o = ConfigService.options;
        if (o.blurViaMango) {
            root.setOption("blur_layer", o.compositorBlur ? 1 : 0);
            root._blurApplied = o.compositorBlur;
        } else if (root._blurApplied) {
            root.setOption("blur_layer", 0);
            root._blurApplied = false;
        }
    }

    onAvailableChanged: if (available) root._syncBlur()

    Connections {
        target: ConfigService.options
        function onCompositorBlurChanged() { root._syncBlur(); }
        function onBlurViaMangoChanged() { root._syncBlur(); }
    }

    Process {
        id: watcher
        command: ["mmsg", "watch", "all-monitors"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => root._handleLine(data)
        }
        // Also fires when the binary is missing (Process.exited is not emitted then).
        onRunningChanged: if (!watcher.running) root._onWatcherStopped()
    }

    Timer {
        id: restartTimer
        onTriggered: if (!watcher.running) watcher.running = true
    }
}
