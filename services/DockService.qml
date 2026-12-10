pragma Singleton

import QtQuick
import Quickshell
import "ConfigDefaults.js" as Defaults

// Persisted bottom App Dock state: pinned desktop entries, visibility mode, and shared geometry.
// Mode: "off" (hidden & unloaded) | "start" (shown when Start Menu is open) | "always" (always shown).
Singleton {
    id: root

    readonly property string mode: {
        const m = String(ConfigService.options.dockMode ?? "start").trim().toLowerCase();
        return (m === "off" || m === "always" || m === "start") ? m : "start";
    }
    readonly property int iconSize: Math.max(36, Math.min(64, Math.round(Number(ConfigService.options.dockIconSize) || 46)))
    readonly property bool alwaysMode: mode === "always"
    readonly property bool startMode: mode === "start"

    // Ordered normalized desktop entry IDs persisted in config.json (QVariantList-safe via toPlain).
    readonly property var appIds: {
        const raw = Defaults.toPlain(ConfigService.options.dockApps || []);
        const out = [];
        const seen = {};
        for (let i = 0; i < raw.length; i++) {
            const k = root.normalizeId(raw[i]);
            if (k !== "" && !seen[k]) {
                seen[k] = true;
                out.push(k);
            }
        }
        return out;
    }

    // Resolved DesktopEntry objects in pinned order (uninstalled entries are silently skipped).
    readonly property var entries: {
        const ids = root.appIds;
        if (ids.length === 0)
            return [];
        const byId = {};
        const apps = AppService.apps;
        for (let i = 0; i < apps.length; i++) {
            const e = apps[i];
            const k = root.entryKey(e);
            if (k !== "" && !byId[k])
                byId[k] = e;
        }
        const out = [];
        for (let j = 0; j < ids.length; j++) {
            const entry = byId[ids[j]];
            if (entry)
                out.push(entry);
        }
        return out;
    }

    readonly property bool hasApps: entries.length > 0
    readonly property bool active: mode !== "off" && hasApps

    // Shared dock pill geometry (used by DockWindow and DropdownPopup's click-through cutout).
    readonly property int tileSize: Math.round(iconSize * Theme.fontScale)
    readonly property int pillPad: Math.round(8 * Theme.fontScale)
    readonly property int tileGap: Math.round(8 * Theme.fontScale)
    readonly property int bottomMargin: Math.max(Theme.edgeMargin * 2, 10)
    readonly property int pillWidth: hasApps
        ? entries.length * tileSize + Math.max(0, entries.length - 1) * tileGap + pillPad * 2 : 0
    readonly property int pillHeight: hasApps ? tileSize + pillPad * 2 : 0
    readonly property int reservedBottom: hasApps ? pillHeight + bottomMargin + Math.round(8 * Theme.fontScale) : 0

    function normalizeId(raw) {
        return String(raw ?? "").trim().replace(/\.desktop$/i, "").toLowerCase();
    }

    function entryKey(entry) {
        if (!entry) return "";
        const id = root.normalizeId(entry.id);
        return id !== "" ? id : root.normalizeId(entry.name);
    }

    function shownOnScreen(screenName) {
        if (!root.active || !screenName)
            return false;
        if (root.mode === "always")
            return true;
        return PopupService.isOpen(PopupService.makeId("start", screenName));
    }

    function isPinned(entry) {
        const k = root.entryKey(entry);
        return k !== "" && root.appIds.indexOf(k) >= 0;
    }

    function setMode(m) {
        const clean = (m === "off" || m === "always" || m === "start") ? m : "start";
        ConfigService.set("dockMode", clean);
        ConfigService.saveNow();
    }

    function setIconSize(sz) {
        const clamped = Math.max(36, Math.min(64, Math.round(Number(sz) || 46)));
        ConfigService.set("dockIconSize", clamped);
    }

    function _commitIds(next) {
        ConfigService.set("dockApps", next);
        ConfigService.saveNow();
    }

    function toggleApp(entry) {
        const k = root.entryKey(entry);
        if (k === "") return;
        const cur = root.appIds.slice();
        const idx = cur.indexOf(k);
        if (idx >= 0) cur.splice(idx, 1);
        else cur.push(k);
        root._commitIds(cur);
    }

    function removeEntry(entry) {
        const k = root.entryKey(entry);
        if (k === "") return;
        root._commitIds(root.appIds.filter(x => x !== k));
    }

    function moveEntry(entry, delta) {
        const k = root.entryKey(entry);
        const cur = root.appIds.slice();
        const idx = cur.indexOf(k);
        const dst = idx + delta;
        if (idx < 0 || dst < 0 || dst >= cur.length)
            return;
        cur.splice(idx, 1);
        cur.splice(dst, 0, k);
        root._commitIds(cur);
    }

    function clearApps() {
        root._commitIds([]);
    }

    function launch(entry) {
        if (!entry) return;
        AppService.launch(entry);
        PopupService.close();
    }
}
