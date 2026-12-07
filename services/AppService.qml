pragma Singleton

import QtQuick
import Quickshell

// Installed applications (DesktopEntries) for the launcher: search + launch.
Singleton {
    id: root

    // Visible apps, sorted by name (DesktopEntries already drops Hidden/NoDisplay).
    readonly property var apps: (DesktopEntries.applications?.values ?? [])
        .filter(e => e && !e.noDisplay && String(e.name ?? "") !== "")
        .sort((a, b) => String(a.name).localeCompare(String(b.name)))

    // Pre-lowercased search index built once per apps change, avoiding regex/split churn per keystroke.
    readonly property var _index: root.apps.map(e => {
        const name = String(e.name).toLowerCase();
        const extra = [e.genericName, e.comment, e.id].concat(Array.from(e.keywords ?? []))
                          .join(" ").toLowerCase();
        return { e: e, name: name, words: name.split(/[\s\-_.]+/), extra: extra };
    })

    property var _iconCache: ({})
    onAppsChanged: root._iconCache = ({})

    // Ranked matches: name starts with → word in name starts with → name contains →
    // generic name / keywords / comment contain. Empty query = every app.
    function search(query, limit) {
        const q = String(query ?? "").trim().toLowerCase();
        const max = limit > 0 ? limit : 60;
        if (q === "")
            return root.apps.slice(0, max);
        const buckets = [[], [], [], []];
        for (const item of root._index) {
            if (item.name.startsWith(q))
                buckets[0].push(item.e);
            else if (item.words.some(w => w.startsWith(q)))
                buckets[1].push(item.e);
            else if (item.name.includes(q))
                buckets[2].push(item.e);
            else if (item.extra.includes(q))
                buckets[3].push(item.e);
        }
        // Index is already sorted alphabetically, so buckets preserve alphabetical order within each rank.
        return buckets[0].concat(buckets[1], buckets[2], buckets[3]).slice(0, max);
    }

    // Terminal apps run inside ConfigService.options.terminal (e.g. "alacritty").
    // Always pass a valid workingDirectory (entry's Path or $HOME) so apps like Alacritty
    // never inherit a deleted CWD if the shell was launched from a removed folder.
    function launch(entry) {
        if (!entry)
            return;
        const cwd = String(entry.workingDirectory || Quickshell.env("HOME") || "/");
        if (entry.runInTerminal && (entry.command?.length ?? 0) > 0) {
            const term = String(ConfigService.options.terminal || "alacritty").trim().split(/\s+/);
            Quickshell.execDetached({
                command: term.concat(["-e"]).concat(Array.from(entry.command)),
                workingDirectory: cwd
            });
        } else if ((entry.command?.length ?? 0) > 0) {
            Quickshell.execDetached({
                command: Array.from(entry.command),
                workingDirectory: cwd
            });
        } else {
            entry.execute();
        }
    }

    function iconSource(entry) {
        const name = String(entry?.icon ?? "");
        if (name === "")
            return "";
        if (name.startsWith("/"))
            return "file://" + name;
        if (Object.prototype.hasOwnProperty.call(root._iconCache, name))
            return root._iconCache[name];
        const resolved = Quickshell.iconPath(name, true);
        root._iconCache[name] = resolved;
        return resolved;
    }
}
