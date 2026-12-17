.pragma library

// Key definitions for the built-in Quicky virtual keyboard.
// Each key object:
//   t:  printable label/text (unshifted)
//   s:  optional shifted label/text
//   k:  optional XKB keysym for wtype -k (BackSpace, Return, Tab, space, Escape, Left...)
//   l:  display label override (for special keys)
//   m:  optional modifier/action ("shift" | "caps" | "ctrl" | "alt" | "super" | "layer" | "hide")
//   w:  relative width weight (default 1.0)
//   sp: true for subtle special-key styling
//   ac: true for accent styling (Enter)
//   rp: true for press-and-hold auto-repeat

function ch(t, s, w) {
    return { t: t, s: s !== undefined ? s : t.toUpperCase(), w: w || 1.0 };
}

function sp(l, k, w, extra) {
    var o = { l: l, k: k, w: w || 1.2, sp: true };
    if (extra) {
        var keys = Object.keys(extra);
        for (var i = 0; i < keys.length; i++) o[keys[i]] = extra[keys[i]];
    }
    return o;
}

function mod(l, m, w) {
    return { l: l, m: m, w: w || 1.25, sp: true };
}

var alphaLandscape = [
    [
        sp("Esc", "Escape", 1.15),
        ch("1", "!"), ch("2", "@"), ch("3", "#"), ch("4", "$"), ch("5", "%"),
        ch("6", "^"), ch("7", "&"), ch("8", "*"), ch("9", "("), ch("0", ")"),
        ch("-", "_"), ch("=", "+"),
        sp("⌫", "BackSpace", 1.85, { rp: true })
    ],
    [
        sp("Tab", "Tab", 1.45),
        ch("q"), ch("w"), ch("e"), ch("r"), ch("t"),
        ch("y"), ch("u"), ch("i"), ch("o"), ch("p"),
        ch("[", "{"), ch("]", "}"), ch("\\", "|", 1.55)
    ],
    [
        mod("Caps", "caps", 1.75),
        ch("a"), ch("s"), ch("d"), ch("f"), ch("g"),
        ch("h"), ch("j"), ch("k"), ch("l"),
        ch(";", ":"), ch("'", "\""),
        sp("Enter", "Return", 2.25, { ac: true })
    ],
    [
        mod("Shift", "shift", 2.2),
        ch("z"), ch("x"), ch("c"), ch("v"), ch("b"),
        ch("n"), ch("m"),
        ch(",", "<"), ch(".", ">"), ch("/", "?"),
        sp("↑", "Up", 1.0, { rp: true }),
        mod("Shift", "shift", 1.8)
    ],
    [
        mod("!@#", "layer", 1.35),
        mod("Ctrl", "ctrl", 1.2),
        mod("Super", "super", 1.25),
        mod("Alt", "alt", 1.2),
        sp("Space", "space", 5.0, { rp: true }),
        sp("←", "Left", 1.0, { rp: true }),
        sp("↓", "Down", 1.0, { rp: true }),
        sp("→", "Right", 1.0, { rp: true }),
        mod("⌄", "hide", 1.0)
    ]
];

var alphaPortrait = [
    [ch("1", "!"), ch("2", "@"), ch("3", "#"), ch("4", "$"), ch("5", "%"), ch("6", "^"), ch("7", "&"), ch("8", "*"), ch("9", "("), ch("0", ")")],
    [ch("q"), ch("w"), ch("e"), ch("r"), ch("t"), ch("y"), ch("u"), ch("i"), ch("o"), ch("p")],
    [ch("a"), ch("s"), ch("d"), ch("f"), ch("g"), ch("h"), ch("j"), ch("k"), ch("l")],
    [mod("⇧", "shift", 1.5), ch("z"), ch("x"), ch("c"), ch("v"), ch("b"), ch("n"), ch("m"), sp("⌫", "BackSpace", 1.5, { rp: true })],
    [mod("!@#", "layer", 1.4), mod("Ctrl", "ctrl", 1.2), ch(",", "<", 0.9), sp("Space", "space", 3.4, { rp: true }), ch(".", ">", 0.9), sp("↵", "Return", 1.4, { ac: true }), mod("⌄", "hide", 0.9)]
];

var symLandscape = [
    [
        sp("Esc", "Escape", 1.15),
        sp("F1", "F1", 1.0), sp("F2", "F2", 1.0), sp("F3", "F3", 1.0), sp("F4", "F4", 1.0),
        sp("F5", "F5", 1.0), sp("F6", "F6", 1.0), sp("F7", "F7", 1.0), sp("F8", "F8", 1.0),
        sp("F9", "F9", 1.0), sp("F10", "F10", 1.0), sp("F11", "F11", 1.0), sp("F12", "F12", 1.0),
        sp("Del", "Delete", 1.85, { rp: true })
    ],
    [
        ch("`", "~"), ch("!", "!"), ch("@", "@"), ch("#", "#"), ch("$", "$"),
        ch("%", "%"), ch("^", "^"), ch("&", "&"), ch("*", "*"), ch("(", "("),
        ch(")", ")"), ch("_", "_"), ch("+", "+"),
        sp("⌫", "BackSpace", 1.85, { rp: true })
    ],
    [
        sp("Tab", "Tab", 1.35),
        ch("{", "{"), ch("}", "}"), ch("[", "["), ch("]", "]"),
        ch("|", "|"), ch("\\", "\\"), ch(":", ":"), ch("\"", "\""),
        ch("<", "<"), ch(">", ">"), ch("?", "?"),
        sp("Enter", "Return", 2.0, { ac: true })
    ],
    [
        sp("Home", "Home", 1.5), sp("End", "End", 1.5),
        sp("PgUp", "Prior", 1.5), sp("PgDn", "Next", 1.5),
        ch("-", "-"), ch("=", "="), ch(";", ";"), ch("'", "'"),
        ch(",", ","), ch(".", "."), ch("/", "/"),
        sp("↑", "Up", 1.0, { rp: true }),
        sp("Ins", "Insert", 1.4)
    ],
    [
        mod("ABC", "layer", 1.35),
        mod("Ctrl", "ctrl", 1.2),
        mod("Super", "super", 1.25),
        mod("Alt", "alt", 1.2),
        sp("Space", "space", 5.0, { rp: true }),
        sp("←", "Left", 1.0, { rp: true }),
        sp("↓", "Down", 1.0, { rp: true }),
        sp("→", "Right", 1.0, { rp: true }),
        mod("⌄", "hide", 1.0)
    ]
];

var symPortrait = [
    [ch("!", "!"), ch("@", "@"), ch("#", "#"), ch("$", "$"), ch("%", "%"), ch("^", "^"), ch("&", "&"), ch("*", "*"), ch("(", "("), ch(")", ")")],
    [ch("-", "-"), ch("_", "_"), ch("=", "="), ch("+", "+"), ch("[", "["), ch("]", "]"), ch("{", "{"), ch("}", "}"), ch("\\", "\\"), ch("|", "|")],
    [ch("`", "~"), ch(";", ";"), ch(":", ":"), ch("'", "'"), ch("\"", "\""), ch("/", "/"), ch("?", "?"), ch("<", "<"), ch(">", ">")],
    [sp("Tab", "Tab", 1.3), sp("Esc", "Escape", 1.3), sp("←", "Left", 1.1, { rp: true }), sp("↑", "Up", 1.1, { rp: true }), sp("↓", "Down", 1.1, { rp: true }), sp("→", "Right", 1.1, { rp: true }), sp("Del", "Delete", 1.4, { rp: true }), sp("⌫", "BackSpace", 1.6, { rp: true })],
    [mod("ABC", "layer", 1.4), mod("Alt", "alt", 1.2), mod("Super", "super", 1.2), sp("Space", "space", 3.4, { rp: true }), sp("↵", "Return", 1.5, { ac: true }), mod("⌄", "hide", 1.0)]
];

function rowsFor(layer, compact) {
    if (layer === "sym") return compact ? symPortrait : symLandscape;
    return compact ? alphaPortrait : alphaLandscape;
}
