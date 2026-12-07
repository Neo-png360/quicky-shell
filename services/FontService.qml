pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Installed font families that are usable as the bar font: scalable (no X11 bitmap .pcf
// fonts such as "Arabic Newspaper") and covering Latin text (no hieroglyph/symbol-only sets,
// whose missing letters Qt would borrow from a random bitmap font). Read once from fontconfig:
//   fc-list --format '%{family[0]}\n' ':scalable=true:lang=en'
// Without fc-list it falls back to Qt.fontFamilies() minus obvious bitmap names, and
// `verified` stays false (Theme then relies on its metric check alone).
Singleton {
    id: root

    readonly property var families: _verified ? _families : _fallback
    readonly property bool verified: _verified          // list came from fontconfig
    readonly property bool loading: listProc.running

    property var _families: []
    property bool _verified: false
    readonly property var _fallback: {
        const junk = /\.(pcf|bdf|pfb|pfa|snf)(\.gz)?$|^MUTT ClearlyU|^cursor$/i;
        return root._unique(Qt.fontFamilies().filter(f => !junk.test(f)));
    }

    // True when `family` may be used as the bar font (always true until fc-list answered).
    function usable(family) {
        return !root._verified || root._families.indexOf(family) >= 0;
    }

    function refresh() {
        if (!listProc.running)
            listProc.running = true;
    }

    function _unique(list) {
        const seen = {};
        const out = [];
        for (const raw of list) {
            const f = String(raw ?? "").trim();
            if (f !== "" && !seen[f]) {
                seen[f] = true;
                out.push(f);
            }
        }
        return out.sort((a, b) => a.localeCompare(b, undefined, { sensitivity: "base" }));
    }

    Process {
        id: listProc
        property bool began: false
        command: ["fc-list", "--format", "%{family[0]}\\n", ":scalable=true:lang=en"]
        stdout: StdioCollector {
            onStreamFinished: {
                // fc-list may escape "-" and "," in names as "\-"/"\,".
                const list = root._unique(this.text.split("\n").map(l => l.replace(/\\(.)/g, "$1")));
                if (list.length > 0) {
                    root._families = list;
                    root._verified = true;
                }
            }
        }
        onStarted: listProc.began = true
        onRunningChanged: {
            if (listProc.running)
                return;
            if (!listProc.began)
                console.warn("[FontService] fc-list not found; font list is unfiltered");
            listProc.began = false;
        }
    }

    Component.onCompleted: root.refresh()
}
