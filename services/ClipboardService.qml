pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// RAM-only clipboard history (text + images) backed by wl-clipboard (`wl-paste` / `wl-copy`).
// Payloads live strictly on tmpfs ($XDG_RUNTIME_DIR or /dev/shm), never on disk, so everything
// wipes automatically on reboot (and on shell restart/clear).
Singleton {
    id: root

    readonly property int maxEntries: 30
    readonly property int maxTotalBytes: 33554432   // 32 MiB total cap in tmpfs (RAM)
    readonly property string ramDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/dev/shm")
                                     + "/quicky-clipboard-" + Quickshell.processId
    readonly property string _hookScript: Quickshell.shellPath("services/clipboard/capture.sh")

    readonly property var entries: _entries
    readonly property int count: _entries.length
    readonly property int totalBytes: {
        let sum = 0;
        for (const e of _entries)
            sum += e.bytes;
        return sum;
    }
    readonly property bool available: !_missing

    property var _entries: []               // newest first; replaced, never mutated in place
    property bool _missing: false           // wl-paste not installed
    property bool _warned: false
    property bool _ready: false

    // Filter by kind ("all" | "text" | "image") and optional substring query.
    function search(query, filter) {
        const q = String(query ?? "").trim().toLowerCase();
        const kind = String(filter ?? "all");
        const out = [];
        for (const e of root._entries) {
            if (kind !== "all" && e.kind !== kind)
                continue;
            if (q !== "") {
                const hay = e.kind === "text"
                    ? e.previewLower
                    : ("image " + e.mime + " " + root.formatBytes(e.bytes)).toLowerCase();
                if (hay.indexOf(q) < 0)
                    continue;
            }
            out.push(e);
        }
        return out;
    }

    function copy(item) {
        if (!item?.path || !item?.mime)
            return;
        Quickshell.execDetached(["sh", "-c", "wl-copy --type \"$1\" < \"$2\"", "_", item.mime, item.path]);
    }

    function remove(item) {
        if (!item?.path)
            return;
        root._entries = root._entries.filter(e => e.path !== item.path);
        root._unlink(item.path);
    }

    function clear() {
        root._entries = [];
        Quickshell.execDetached(["sh", "-c", "[ -d \"$1\" ] && find \"$1\" -mindepth 1 -delete", "_", root.ramDir]);
    }

    function formatBytes(b) {
        const n = Number(b) || 0;
        if (n < 1024)
            return n + " B";
        if (n < 1048576)
            return (n / 1024).toFixed(n < 10240 ? 1 : 0) + " KB";
        return (n / 1048576).toFixed(1) + " MB";
    }

    function _unlink(path) {
        if (path && path.startsWith(root.ramDir + "/"))
            Quickshell.execDetached(["rm", "-f", path]);
    }

    function _onCaptured(line) {
        const s = String(line ?? "").trim();
        if (s === "")
            return;
        let data = null;
        try {
            data = JSON.parse(s);
        } catch (e) {
            return;
        }
        if (!data?.path || !data?.hash || (data.kind !== "text" && data.kind !== "image"))
            return;

        const now = Date.now();
        const cur = root._entries;
        const dupIdx = cur.findIndex(e => e.hash === data.hash);

        if (dupIdx >= 0) {
            // Identical content already tracked (e.g. re-copied from the menu): drop the duplicate
            // tmpfs file and bump the existing entry to the top.
            if (data.path !== cur[dupIdx].path)
                root._unlink(data.path);
            const bumped = Object.assign({}, cur[dupIdx], { time: now });
            const next = [bumped];
            for (let i = 0; i < cur.length; i++) {
                if (i !== dupIdx)
                    next.push(cur[i]);
            }
            root._entries = next;
            return;
        }

        const preview = String(data.preview ?? "");
        const item = {
            kind: data.kind,
            mime: String(data.mime ?? ""),
            path: String(data.path),
            hash: String(data.hash),
            bytes: Number(data.bytes) || 0,
            lines: Number(data.lines) || 1,
            preview: preview,
            previewLower: preview.toLowerCase(),
            time: now
        };
        const next = [item].concat(cur);
        let total = 0;
        for (const e of next)
            total += e.bytes;
        while (next.length > root.maxEntries || (next.length > 1 && total > root.maxTotalBytes)) {
            const evicted = next.pop();
            total -= evicted.bytes;
            root._unlink(evicted.path);
        }
        root._entries = next;
    }

    function _onWatchStopped(proc, restartTimer) {
        if (proc.running)
            return;
        if (!proc.began) {
            root._missing = true;
            if (!root._warned) {
                console.warn("[ClipboardService] wl-paste not found (install wl-clipboard)");
                root._warned = true;
            }
        } else if (!root._missing && root._ready) {
            restartTimer.restart();
        }
        proc.began = false;
    }

    // Prepare a fresh private tmpfs folder (removing any stale folders from previous runs).
    Process {
        id: initProc
        command: ["sh", "-c", "rm -rf \"$(dirname \"$1\")\"/quicky-clipboard-* && mkdir -p -m 700 \"$1\"", "_", root.ramDir]
        running: true
        onExited: {
            root._ready = true;
            if (!root._missing) {
                textWatch.running = true;
                imageWatch.running = true;
            }
        }
    }

    Process {
        id: textWatch
        property bool began: false
        command: ["wl-paste", "--type", "text", "--watch", "sh", root._hookScript, "text", root.ramDir]
        stdout: SplitParser { splitMarker: "\n"; onRead: line => root._onCaptured(line) }
        onStarted: textWatch.began = true
        onRunningChanged: root._onWatchStopped(textWatch, textRestart)
    }

    Process {
        id: imageWatch
        property bool began: false
        command: ["wl-paste", "--type", "image", "--watch", "sh", root._hookScript, "image", root.ramDir]
        stdout: SplitParser { splitMarker: "\n"; onRead: line => root._onCaptured(line) }
        onStarted: imageWatch.began = true
        onRunningChanged: root._onWatchStopped(imageWatch, imageRestart)
    }

    Timer { id: textRestart; interval: 3000; onTriggered: if (root._ready && !root._missing && !textWatch.running) textWatch.running = true }
    Timer { id: imageRestart; interval: 3000; onTriggered: if (root._ready && !root._missing && !imageWatch.running) imageWatch.running = true }

    Component.onDestruction: Quickshell.execDetached(["rm", "-rf", root.ramDir])
}
