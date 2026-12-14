pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ConfigDefaults.js" as Defaults
import "ThemeStore.js" as Store

// Color presets backed by JSON files in <shell>/themes/*.json.
Singleton {
    id: root

    readonly property var names: _names
    readonly property var presets: _presets
    readonly property int version: _version
    readonly property bool saving: _saving
    readonly property string lastError: _lastError
    readonly property string themesDir: Quickshell.shellPath("themes")
    readonly property string _scriptPath: Quickshell.shellPath("scripts/themes.sh")

    property var _names: []
    property var _presets: ({})
    property var _slugs: ({})
    property var _wallpapers: ({})
    property int _version: 0
    property bool _saving: false
    property string _lastError: ""
    property var _pendingSave: null
    property string _saveErr: ""
    property bool _saveExited: false
    property bool _saveErrDone: false
    property int _saveExitCode: 0

    signal themeSaved(string name)

    function get(name) { return root._presets[name] ?? null; }
    function wallpaperRaw(name) { return String(root._wallpapers[name] ?? "").trim(); }

    function resolveWallpaperPath(raw) {
        const w = String(raw ?? "").trim();
        if (w === "") return "";
        if (w.startsWith("~/")) {
            const home = Quickshell.env("HOME") || "";
            return home !== "" ? home + w.slice(1) : w;
        }
        return w.startsWith("/") ? w : Quickshell.shellPath(w);
    }

    function wallpaperPath(name) { return root.resolveWallpaperPath(root.wallpaperRaw(name)); }

    function wallpaperUrl(name) {
        const p = root.wallpaperPath(name);
        return p !== "" ? "file://" + p.replace(/%/g, "%25").replace(/#/g, "%23").replace(/\?/g, "%3F") : "";
    }

    function slugFor(rawName) { return Store.slugify(rawName); }

    function existingNameFor(rawName) {
        const slug = Store.slugify(rawName);
        if (slug === "") return "";
        for (const name of root._names)
            if (root._slugs[name] === slug) return name;
        return "";
    }

    function findMatchingPreset(currentColors) {
        return Store.findMatchingPreset(currentColors, root._names, root._presets, Defaults.colorKeys);
    }

    function clearError() { root._lastError = ""; }

    function reload() {
        if (listProc.running) return;
        listProc.command = ["bash", root._scriptPath, "list", root.themesDir];
        listProc.running = true;
    }

    function saveTheme(rawName, sourceOptions) {
        if (root._saving) return false;
        const name = Store.cleanName(rawName);
        const slug = Store.slugify(name);
        if (name === "" || slug === "") {
            root._lastError = "Enter a name with letters or numbers.";
            return false;
        }
        const colors = {};
        for (const k of Defaults.colorKeys)
            colors[k] = String(sourceOptions?.[k] ?? Defaults.values[k]).trim().toUpperCase();
        const existing = root.existingNameFor(name);
        const wall = (existing !== "" ? root.wallpaperRaw(existing) : "")
            || String(sourceOptions?.themeWallpaper ?? "").trim();
        const payload = Store.serializeTheme(name, colors, Defaults.colorKeys, wall);
        root._lastError = "";
        root._saveErr = "";
        root._saveExited = false;
        root._saveErrDone = false;
        root._saving = true;
        root._pendingSave = { name: name, slug: slug, colors: colors, wallpaper: wall };
        saveProc.command = ["bash", root._scriptPath, "save", root.themesDir, slug, payload];
        saveProc.running = true;
        return true;
    }

    function _applyLoaded(text) {
        const res = Store.parseListOutput(text, Defaults.values, Defaults.colorKeys);
        for (const w of res.warnings) console.warn("[ThemePresets]", w);
        if (res.names.length === 0) return;
        root._presets = res.presets;
        root._slugs = res.slugs;
        root._wallpapers = res.wallpapers;
        root._names = res.names;
        root._version += 1;
    }

    function _commitSave(entry) {
        const nextPresets = Object.assign({}, root._presets);
        const nextSlugs = Object.assign({}, root._slugs);
        const nextWalls = Object.assign({}, root._wallpapers);
        for (const existing of Object.keys(nextSlugs)) {
            if (nextSlugs[existing] === entry.slug && existing !== entry.name) {
                delete nextPresets[existing];
                delete nextSlugs[existing];
                delete nextWalls[existing];
            }
        }
        nextPresets[entry.name] = Object.assign({}, entry.colors);
        nextSlugs[entry.name] = entry.slug;
        if (entry.wallpaper) nextWalls[entry.name] = entry.wallpaper;
        else delete nextWalls[entry.name];
        root._presets = nextPresets;
        root._slugs = nextSlugs;
        root._wallpapers = nextWalls;
        root._names = Store.sortNames(Object.keys(nextPresets));
        root._version += 1;
        ConfigService.set("themePreset", entry.name);
        root.themeSaved(entry.name);
    }

    function _finishSave() {
        if (!root._saveExited || !root._saveErrDone) return;
        const entry = root._pendingSave;
        root._pendingSave = null;
        root._saving = false;
        if (root._saveExitCode === 0 && entry) {
            root._commitSave(entry);
        } else {
            root._lastError = root._saveErr || "Could not save theme file.";
            console.warn("[ThemePresets] save failed:", root._lastError);
        }
    }

    Component.onCompleted: {
        const init = Store.initialState();
        root._presets = init.presets;
        root._slugs = init.slugs;
        root._wallpapers = init.wallpapers;
        root._names = init.names;
        root.reload();
    }

    Process {
        id: listProc
        stdout: StdioCollector { onStreamFinished: root._applyLoaded(this.text) }
        stderr: StdioCollector {
            onStreamFinished: {
                const err = String(this.text || "").trim();
                if (err !== "") console.warn("[ThemePresets]", err);
            }
        }
    }

    Process {
        id: saveProc
        stderr: StdioCollector {
            onStreamFinished: { root._saveErr = String(this.text || "").trim(); root._saveErrDone = true; root._finishSave(); }
        }
        onExited: exitCode => {
            saveProc.command = [];
            root._saveExitCode = exitCode;
            root._saveExited = true;
            root._finishSave();
        }
    }
}
