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

    // Ranked matches: name starts with → word in name starts with → name contains →
    // generic name / keywords / comment contain. Empty query = every app.
    function search(query, limit) {
        const q = String(query ?? "").trim().toLowerCase();
        const max = limit > 0 ? limit : 60;
        if (q === "")
            return root.apps.slice(0, max);
        const scored = [];
        for (const e of root.apps) {
            const name = String(e.name).toLowerCase();
            let score = -1;
            if (name.startsWith(q))
                score = 0;
            else if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
                score = 1;
            else if (name.includes(q))
                score = 2;
            else {
                const extra = [e.genericName, e.comment, e.id].concat(Array.from(e.keywords ?? []))
                                  .join(" ").toLowerCase();
                if (extra.includes(q))
                    score = 3;
            }
            if (score >= 0)
                scored.push({ e: e, score: score });
        }
        scored.sort((a, b) => a.score - b.score || String(a.e.name).localeCompare(String(b.e.name)));
        return scored.slice(0, max).map(s => s.e);
    }

    // Terminal apps run inside ConfigService.options.terminal (e.g. "alacritty").
    function launch(entry) {
        if (!entry)
            return;
        if (entry.runInTerminal && (entry.command?.length ?? 0) > 0) {
            const term = String(ConfigService.options.terminal || "alacritty").trim().split(/\s+/);
            Quickshell.execDetached(term.concat(["-e"]).concat(Array.from(entry.command)));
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
        return Quickshell.iconPath(name, true);
    }
}
