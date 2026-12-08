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

    // Search index and icon path cache are built lazily while LauncherMenu is open and
    // cleared on close via releaseCache() so closed launcher state takes minimal RAM.
    property var _index: null
    property var _iconCache: ({})
    onAppsChanged: root.releaseCache()

    function releaseCache() {
        root._index = null;
        root._iconCache = ({});
    }

    function _ensureIndex() {
        if (root._index !== null)
            return root._index;
        root._index = root.apps.map(e => {
            const name = String(e.name).toLowerCase();
            const extra = [e.genericName, e.comment, e.id].concat(Array.from(e.keywords ?? []))
                              .join(" ").toLowerCase();
            return { e: e, name: name, words: name.split(/[\s\-_.]+/), extra: extra };
        });
        return root._index;
    }

    // Ranked matches: name starts with → word in name starts with → name contains →
    // generic name / keywords / comment contain. Empty query = every app.
    function search(query, limit) {
        const q = String(query ?? "").trim().toLowerCase();
        const max = limit > 0 ? limit : 60;
        if (q === "")
            return root.apps.slice(0, max);
        const buckets = [[], [], [], []];
        for (const item of root._ensureIndex()) {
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

    // Launch a Terminal=true command via configured terminal, $TERMINAL, xdg-terminal-exec,
    // or whichever installed terminal emulator is found first.
    readonly property string _termLauncher:
        'run(){ t="$1"; shift; ' +
        'case "$t" in *" -e"|*" -x"|*" --") exec $t "$@";; *" "*) exec $t -e "$@";; esac; ' +
        'case "${t##*/}" in xdg-terminal-exec) exec "$t" "$@";; wezterm) exec "$t" start -- "$@";; ' +
        'gnome-terminal|kgx|ptyxis) exec "$t" -- "$@";; xfce4-terminal) exec "$t" -x "$@";; ' +
        '*) exec "$t" -e "$@";; esac; }; ' +
        'cfg="$1"; shift; ' +
        '[ -n "$cfg" ] && [ "$cfg" != "auto" ] && command -v "${cfg%% *}" >/dev/null 2>&1 && run "$cfg" "$@"; ' +
        '[ -n "${TERMINAL:-}" ] && command -v "${TERMINAL%% *}" >/dev/null 2>&1 && run "$TERMINAL" "$@"; ' +
        'for t in xdg-terminal-exec foot kitty ghostty alacritty wezterm rio konsole gnome-terminal kgx ptyxis xfce4-terminal tilix st urxvt xterm; do ' +
        'command -v "$t" >/dev/null 2>&1 && run "$t" "$@"; done'

    function launch(entry) {
        if (!entry)
            return;
        if (entry.runInTerminal && (entry.command?.length ?? 0) > 0) {
            const cfg = String(ConfigService.options.terminal ?? "").trim();
            Quickshell.execDetached(["sh", "-c", root._termLauncher, "_", cfg].concat(Array.from(entry.command)));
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
