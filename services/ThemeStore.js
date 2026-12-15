.pragma library

// Pure parsing, validation, sorting, and serialization helpers for themes/*.json.

var builtinOrder = ["Mockup Green", "Nord Frost", "Stardust", "Cupcake", "Black", "White"];

// Fallback copies so frame 0 always has presets even before themes/*.json finishes loading.
var builtins = {
    "Mockup Green": {
        colorIslandBg: "#0B0D0C", colorCardBg: "#161C19", colorBadgeFill: "#00A859", colorForeground: "#000000",
        colorAccent: "#3DFF9A", colorBorder: "#2A2F2C", colorText: "#E6ECE8",
        colorUrgent: "#FF4D4D", colorCapsule: "#E6ECE8"
    },
    "Nord Frost": {
        colorIslandBg: "#2E3440", colorCardBg: "#3B4252", colorBadgeFill: "#88C0D0", colorForeground: "#2E3440",
        colorAccent: "#ECEFF4", colorBorder: "#4C566A", colorText: "#ECEFF4",
        colorUrgent: "#BF616A", colorCapsule: "#E5E9F0"
    },
    "Stardust": {
        colorIslandBg: "#142923", colorCardBg: "#1E3D34", colorBadgeFill: "#E8A355", colorForeground: "#18221D",
        colorAccent: "#8EE4C4", colorBorder: "#3B5E52", colorText: "#EDF7F1",
        colorUrgent: "#E9533A", colorCapsule: "#F2F6B6"
    },
    "Cupcake": {
        colorIslandBg: "#221A1D", colorCardBg: "#302429", colorBadgeFill: "#C97E8D", colorForeground: "#1E1518",
        colorAccent: "#D9AD98", colorBorder: "#523E46", colorText: "#EAE0DC",
        colorUrgent: "#D44D50", colorCapsule: "#DEC5B9"
    },
    "Black": {
        colorIslandBg: "#08080A", colorCardBg: "#121316", colorBadgeFill: "#EAECEF", colorForeground: "#0A0B0D",
        colorAccent: "#FFFFFF", colorBorder: "#2C2F36", colorText: "#F2F4F7",
        colorUrgent: "#FF4D4D", colorCapsule: "#F2F4F7"
    },
    "White": {
        colorIslandBg: "#D6DAE0", colorCardBg: "#E5E8ED", colorBadgeFill: "#272B33", colorForeground: "#F3F5F8",
        colorAccent: "#181B20", colorBorder: "#98A0AB", colorText: "#1B1E24",
        colorUrgent: "#D63B3B", colorCapsule: "#272B33"
    }
};

var builtinWallpapers = {
    "Mockup Green": "assets/wallpapers/green.png",
    "Nord Frost": "assets/wallpapers/blue.png",
    "Stardust": "assets/wallpapers/sdc.png",
    "Cupcake": "assets/wallpapers/cupcake.png",
    "Black": "assets/wallpapers/black.png",
    "White": "assets/wallpapers/white.png"
};

var _hexRe = /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;

function _liftHex(hex, amt) {
    var h = String(hex ?? "").replace("#", "");
    if (h.length === 8) h = h.slice(2);
    if (h.length !== 6) return "#3B4252";
    var out = "#";
    for (var i = 0; i < 6; i += 2) {
        var v = Math.min(255, Math.round(parseInt(h.slice(i, i + 2), 16) + 255 * amt));
        out += v.toString(16).padStart(2, "0");
    }
    return out.toUpperCase();
}

function cleanName(raw) {
    return String(raw ?? "").trim().replace(/\s+/g, " ");
}

// Convert a human theme name into a safe filename stem matching ^[a-z0-9][a-z0-9_-]{0,63}$.
function slugify(raw) {
    var s = cleanName(raw).toLowerCase()
        .replace(/[^a-z0-9_-]+/g, "-")
        .replace(/-+/g, "-")
        .replace(/^[-_]+|[-_]+$/g, "")
        .slice(0, 64)
        .replace(/[-_]+$/g, "");
    return /^[a-z0-9]/.test(s) ? s : "";
}

function displayNameFromFile(filename) {
    var stem = String(filename ?? "").replace(/\.json$/i, "");
    return stem.replace(/[-_]+/g, " ").trim().replace(/\b[a-z]/g, function(ch) {
        return ch.toUpperCase();
    });
}

function sortNames(list) {
    return list.slice().sort(function(a, b) {
        var ia = builtinOrder.indexOf(a);
        var ib = builtinOrder.indexOf(b);
        if (ia >= 0 && ib >= 0) return ia - ib;
        if (ia >= 0) return -1;
        if (ib >= 0) return 1;
        return a.localeCompare(b, undefined, { sensitivity: "base" });
    });
}

function normalizeTheme(raw, filename, defaults, colorKeys) {
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return null;
    var name = cleanName(raw.name) || displayNameFromFile(filename);
    var slug = slugify(String(filename ?? "").replace(/\.json$/i, "")) || slugify(name);
    if (name === "" || slug === "")
        return null;
    var colors = {};
    var validCount = 0;
    for (var i = 0; i < colorKeys.length; i++) {
        var k = colorKeys[i];
        var v = String(raw[k] ?? "").trim();
        if (_hexRe.test(v)) {
            colors[k] = v.toUpperCase();
            validCount++;
        } else {
            colors[k] = String(defaults[k] ?? "#000000").toUpperCase();
        }
    }
    if (validCount === 0)
        return null;
    if (!_hexRe.test(String(raw.colorCardBg ?? "").trim()) && colors.colorIslandBg)
        colors.colorCardBg = _liftHex(colors.colorIslandBg, 0.06);
    var wall = typeof raw.wallpaper === "string" ? raw.wallpaper.trim() : "";
    if (wall === "" && Object.prototype.hasOwnProperty.call(builtinWallpapers, name))
        wall = builtinWallpapers[name];
    return { name: name, slug: slug, file: filename, colors: colors, wallpaper: wall };
}

function parseListOutput(text, defaults, colorKeys) {
    var src = String(text ?? "");
    var re = /^<<<THEME:([^>\r\n]+\.json)>>>\r?$/gm;
    var matches = [];
    var m;
    while ((m = re.exec(src)) !== null) {
        matches.push({ file: m[1], start: m.index + m[0].length, headerStart: m.index });
    }
    var presets = {};
    var slugs = {};
    var wallpapers = {};
    var bySlug = Object.create(null);
    var warnings = [];
    for (var i = 0; i < matches.length; i++) {
        var cur = matches[i];
        var end = i + 1 < matches.length ? matches[i + 1].headerStart : src.length;
        var body = src.slice(cur.start, end).trim();
        if (body === "") continue;
        try {
            var parsed = JSON.parse(body);
            var entry = normalizeTheme(parsed, cur.file, defaults, colorKeys);
            if (!entry) {
                warnings.push("skipped invalid theme: " + cur.file);
                continue;
            }
            if (bySlug[entry.slug] && bySlug[entry.slug] !== entry.name) {
                delete presets[bySlug[entry.slug]];
                delete slugs[bySlug[entry.slug]];
                delete wallpapers[bySlug[entry.slug]];
            }
            presets[entry.name] = entry.colors;
            slugs[entry.name] = entry.slug;
            if (entry.wallpaper !== "")
                wallpapers[entry.name] = entry.wallpaper;
            else
                delete wallpapers[entry.name];
            bySlug[entry.slug] = entry.name;
        } catch (err) {
            warnings.push("failed to parse " + cur.file + ": " + err);
        }
    }
    var names = sortNames(Object.keys(presets));
    return { names: names, presets: presets, slugs: slugs, wallpapers: wallpapers, warnings: warnings };
}

function initialState() {
    var presets = {};
    var slugs = {};
    var wallpapers = {};
    for (var i = 0; i < builtinOrder.length; i++) {
        var name = builtinOrder[i];
        presets[name] = Object.assign({}, builtins[name]);
        slugs[name] = slugify(name);
        if (builtinWallpapers[name])
            wallpapers[name] = builtinWallpapers[name];
    }
    return { names: builtinOrder.slice(), presets: presets, slugs: slugs, wallpapers: wallpapers };
}

function serializeTheme(name, colors, colorKeys, wallpaper) {
    var obj = { name: cleanName(name) };
    for (var i = 0; i < colorKeys.length; i++) {
        var k = colorKeys[i];
        obj[k] = String(colors[k] ?? "").trim().toUpperCase();
    }
    var w = typeof wallpaper === "string" ? wallpaper.trim() : "";
    if (w !== "")
        obj.wallpaper = w;
    return JSON.stringify(obj, null, 2);
}

function colorsMatch(a, b, colorKeys) {
    if (!a || !b) return false;
    for (var i = 0; i < colorKeys.length; i++) {
        var k = colorKeys[i];
        if (String(a[k] ?? "").toUpperCase() !== String(b[k] ?? "").toUpperCase())
            return false;
    }
    return true;
}

function findMatchingPreset(currentColors, names, presets, colorKeys) {
    for (var i = 0; i < names.length; i++) {
        if (colorsMatch(currentColors, presets[names[i]], colorKeys))
            return names[i];
    }
    return "";
}

function mergeCustomThemes(baseState, rawCustomList, defaults, colorKeys) {
    var presets = Object.assign({}, baseState.presets || {});
    var slugs = Object.assign({}, baseState.slugs || {});
    var wallpapers = Object.assign({}, baseState.wallpapers || {});
    var bySlug = Object.create(null);
    var baseNames = Object.keys(presets);
    for (var b = 0; b < baseNames.length; b++)
        bySlug[slugs[baseNames[b]] || slugify(baseNames[b])] = baseNames[b];

    var list = Array.isArray(rawCustomList) ? rawCustomList : [];
    for (var i = 0; i < list.length; i++) {
        var entry = normalizeTheme(list[i], "", defaults, colorKeys);
        if (!entry) continue;
        if (bySlug[entry.slug] && bySlug[entry.slug] !== entry.name) {
            delete presets[bySlug[entry.slug]];
            delete slugs[bySlug[entry.slug]];
            delete wallpapers[bySlug[entry.slug]];
        }
        presets[entry.name] = entry.colors;
        slugs[entry.name] = entry.slug;
        if (entry.wallpaper !== "")
            wallpapers[entry.name] = entry.wallpaper;
        else
            delete wallpapers[entry.name];
        bySlug[entry.slug] = entry.name;
    }
    return { names: sortNames(Object.keys(presets)), presets: presets, slugs: slugs, wallpapers: wallpapers };
}

function upsertCustomTheme(rawCustomList, name, colors, colorKeys, wallpaper) {
    var clean = cleanName(name);
    var slug = slugify(clean);
    if (clean === "" || slug === "")
        return null;
    var entry = { name: clean };
    for (var i = 0; i < colorKeys.length; i++) {
        var k = colorKeys[i];
        entry[k] = String(colors[k] ?? "").trim().toUpperCase();
    }
    var w = typeof wallpaper === "string" ? wallpaper.trim() : "";
    if (w !== "")
        entry.wallpaper = w;

    var list = Array.isArray(rawCustomList) ? rawCustomList : [];
    var out = [];
    var replaced = false;
    for (var j = 0; j < list.length; j++) {
        var item = list[j];
        if (!item || typeof item !== "object") continue;
        var itemSlug = slugify(item.name || "");
        if (itemSlug === slug) {
            out.push(entry);
            replaced = true;
        } else {
            out.push(item);
        }
    }
    if (!replaced)
        out.push(entry);
    return out;
}
