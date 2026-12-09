pragma Singleton

import QtQuick
import Quickshell
import "ConfigDefaults.js" as Defaults

// Derived, read-only design tokens. Visual code reads ONLY from here (never raw hex values).
// Persisted inputs live in ConfigService.options; this file turns them into sizes/colors/durations.
Singleton {
    id: root

    readonly property var o: ConfigService.options

    // ── Bar geometry (scales with barHeight) ────────────────────
    readonly property int barHeight: Math.max(30, Math.min(42, o.barHeight))
    readonly property int edgeMargin: Math.max(0, Math.min(18, o.barMargin))
    readonly property int barOuterHeight: barHeight + edgeMargin * 2
    readonly property int islandSpacing: Math.max(0, o.islandSpacing)
    readonly property int sliderThickness: Math.max(6, Math.min(24, o.sliderThickness))
    readonly property int islandPadding: Math.max(3, Math.round(barHeight * 0.11))
    readonly property int badgeHeight: barHeight - 2 * islandPadding
    readonly property int badgeRadiusMax: 15
    readonly property int badgeRadius: Math.min(o.badgeRadius, badgeRadiusMax, Math.floor(badgeHeight / 2))
    readonly property int islandRadius: Math.min(
        Math.max(o.islandRadius, badgeRadius > 0 ? badgeRadius + islandPadding : 0),
        Math.floor(barHeight / 2))
    readonly property real tagRoundness: Math.max(0, Math.min(100, o.tagRoundness)) / 100   // 0..1
    readonly property int badgeSpacing: Math.max(3, Math.round(barHeight * 0.08))
    readonly property int badgePadding: Math.max(4, Math.round(badgeHeight * 0.28))
    readonly property int iconSize: Math.round(badgeHeight * 0.66)
    readonly property int borderWidth: Math.max(0, o.borderWidth)
    readonly property int thinBorderWidth: Math.min(1, borderWidth)   // menu & OSD panels

    // ── Typography ──────────────────────────────────────────────
    // A custom font is used only if (1) fontconfig lists it as scalable with Latin letters
    // (FontService) and (2) its measured sizes at 100 px look like a normal UI font.
    // The default font skips FontService so fc-list isn't spawned until Settings → FontPicker opens.
    readonly property string requestedFont: o.fontFamily
    readonly property bool _isDefaultFont: requestedFont === "" || requestedFont === Defaults.values.fontFamily
    readonly property bool _fontListed: !_isDefaultFont && FontService.usable(requestedFont)
    readonly property real _fontLine: _isDefaultFont ? 0 : fontProbe.height
    // Reading fontProbe.font makes these method calls re-run when the family changes.
    readonly property real _fontCap: {
        if (_isDefaultFont)
            return 0;
        void fontProbe.font;
        return fontProbe.tightBoundingRect("H").height;
    }
    readonly property real _fontWidth: {
        if (_isDefaultFont)
            return 0;
        void fontProbe.font;
        return fontProbe.advanceWidth("Hamburgefonstiv") / 15;
    }
    readonly property bool fontUsable: _isDefaultFont
        || (_fontListed
            && _fontLine >= 90 && _fontLine <= 165
            && _fontCap >= 50 && _fontCap <= 85
            && _fontWidth >= 28 && _fontWidth <= 80)
    readonly property string fontFamily: fontUsable && !_isDefaultFont ? requestedFont : Defaults.values.fontFamily

    // Never measures an unlisted font or 100 px glyphs for the default font.
    FontMetrics {
        id: fontProbe
        font.family: root._fontListed ? root.requestedFont : Defaults.values.fontFamily
        font.pixelSize: root._isDefaultFont ? 12 : 100
    }

    readonly property real fontScale: Math.max(0.5, o.fontScale)
    readonly property int fontWeight: Font.Bold
    readonly property int fontSize: Math.max(8, Math.round(badgeHeight * 0.5 * fontScale))
    // Menus scale with fontScale only, so a small bar never makes menus unreadable.
    readonly property int menuFontSize: Math.round(13 * fontScale)
    readonly property int menuFontSizeSmall: Math.round(11 * fontScale)
    readonly property int menuFontSizeLarge: Math.round(16 * fontScale)
    readonly property int menuFontSizeHuge: Math.round(28 * fontScale)

    // ── Menu geometry ───────────────────────────────────────────
    readonly property int menuPadding: Math.round(14 * fontScale)
    readonly property int menuSpacing: Math.round(10 * fontScale)
    readonly property int menuRadius: Math.max(8, o.islandRadius)
    readonly property int menuRowHeight: Math.round(34 * fontScale)
    readonly property int menuIconSize: Math.round(18 * fontScale)
    readonly property int menuWidth: Math.round(300 * fontScale)
    readonly property int menuGap: 6          // distance between bar and dropdown

    // ── Notifications ───────────────────────────────────────────
    readonly property int notifWidth: Math.round(Math.max(240, Math.min(640, o.notifWidth)) * fontScale)
    readonly property int notifRadius: Math.max(0, Math.min(30, o.notifRadius))
    readonly property int notifMinHeight: Math.round(72 * fontScale)   // keeps short cards rectangular

    // ── Colors ──────────────────────────────────────────────────
    readonly property bool frosted: o.compositorBlur
    readonly property real islandOpacity: frosted ? frostedAlpha(o.islandOpacity) : o.islandOpacity
    readonly property real menuOpacity: frosted ? frostedAlpha(o.windowOpacity) : o.windowOpacity
    readonly property bool islandFrosted: frosted && islandOpacity < 0.995
    readonly property bool menuFrosted: frosted && menuOpacity < 0.995
    readonly property real islandFrostStrength: islandFrosted ? Math.min(1, islandOpacity * 2.5) * (1 - islandOpacity) : 0
    readonly property real menuFrostStrength: menuFrosted ? Math.min(1, menuOpacity * 2.5) * (1 - menuOpacity) : 0

    readonly property color islandBg: Qt.alpha(o.colorIslandBg, islandOpacity)
    readonly property color badgeFill: o.colorBadgeFill
    readonly property color badgeFg: o.colorForeground
    readonly property color accent: o.colorAccent
    readonly property color urgent: o.colorUrgent
    readonly property color capsule: o.colorCapsule
    readonly property color capsuleFg: contrastOn(o.colorCapsule)
    readonly property color text: o.colorText
    readonly property color textDim: Qt.alpha(o.colorText, 0.6)
    readonly property color textFaint: Qt.alpha(o.colorText, 0.35)
    readonly property color border: Qt.alpha(o.colorBorder, o.borderOpacity)
    readonly property color frostTint: Qt.alpha(o.colorText, 0.12)

    readonly property color menuBg: Qt.alpha(o.colorIslandBg, menuOpacity)
    readonly property color cardBg: menuFrosted ? Qt.alpha(o.colorCardBg, Math.min(0.92, Math.max(0.28, menuOpacity * 1.15)))
                                                : o.colorCardBg
    readonly property color islandBorder: compositeOver(islandBg, border)
    readonly property color menuBorder: compositeOver(menuBg, border)
    readonly property color surface: menuFrosted ? Qt.alpha(o.colorCardBg, Math.min(0.84, Math.max(0.22, menuOpacity * 0.92)))
                                                 : o.colorCardBg
    readonly property color surfaceHover: compositeOver(surface, Qt.alpha(o.colorText, 0.1))
    readonly property color badgeHover: Qt.lighter(o.colorBadgeFill, 1.12)
    readonly property color badgePressed: Qt.darker(o.colorBadgeFill, 1.15)
    readonly property color badgeDisabled: Qt.alpha(o.colorBadgeFill, 0.28)
    readonly property color tagOccupied: occupiedShade(o.colorBadgeFill)
    readonly property color tagEmpty: Qt.alpha(o.colorText, 0.45)

    // ── Animations ──────────────────────────────────────────────
    readonly property bool animEnabled: o.animationsEnabled && o.animationSpeed > 0
    readonly property int durFast: dur(120)
    readonly property int durNormal: dur(200)
    readonly property int durSlow: dur(320)
    readonly property int easing: Easing.OutCubic

    // Scale a base duration (ms) by the animation speed multiplier; 0 when disabled.
    function dur(ms) {
        return animEnabled ? Math.round(ms * o.animationSpeed) : 0;
    }

    // 20% slider -> 0.03 (almost invisible), 100% -> 1.0 (solid, no blur).
    function frostedAlpha(v) {
        const t = Math.max(0, Math.min(1, (v - 0.2) / 0.8));
        return 0.03 + 0.97 * t * t;
    }

    // Porter-Duff source-over composite of `fg` on top of `bg`.
    function compositeOver(bg, fg) {
        const a = fg.a + bg.a * (1 - fg.a);
        if (a <= 0)
            return "transparent";
        const k = bg.a * (1 - fg.a);
        return Qt.rgba((fg.r * fg.a + bg.r * k) / a,
                       (fg.g * fg.a + bg.g * k) / a,
                       (fg.b * fg.a + bg.b * k) / a, a);
    }

    // Black or white, whichever reads better on `bg`.
    function contrastOn(bg) {
        const c = Qt.alpha(bg, 1.0);
        const luminance = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        return luminance > 0.55 ? "#000000" : "#FFFFFF";
    }

    // Deeper, richer shade of `base` for occupied workspace dots (lifts lightness if already dark).
    function occupiedShade(base) {
        const c = Qt.alpha(base, 1.0);
        const h = c.hslHue < 0 ? 0 : c.hslHue;
        const s = Math.min(1, c.hslSaturation * 1.35);
        const l = c.hslLightness < 0.32 ? Math.min(0.6, c.hslLightness + 0.18)
                                        : Math.max(0.24, Math.min(0.55, c.hslLightness - 0.25));
        return Qt.hsla(h, s, l, 1.0);
    }

    // ── Icons ───────────────────────────────────────────────────
    // Every pack folder must contain the same file names (see ARCHITECTURE.md).
    readonly property var iconPacks: ["default", "minimal"]
    // Every icon name the bar uses (must exist in each pack; the Icons tab previews all of them).
    readonly property var iconNames: [
        "settings", "apps", "search", "spotify", "prev", "play", "pause", "next",
        "speaker", "speaker-low", "speaker-mute", "mic", "mic-mute", "brightness",
        "wifi", "wifi-low", "wifi-off", "ethernet", "bluetooth", "bluetooth-off",
        "battery-full", "battery-half", "battery-low", "battery-charging",
        "cpu", "ram", "gpu", "clipboard", "keyboard", "calendar", "power", "lock", "reboot", "logout", "suspend",
        "chevron-left", "chevron-right", "check", "refresh", "close",
        "weather-sun", "weather-moon", "weather-partly", "weather-cloud",
        "weather-fog", "weather-rain", "weather-snow", "weather-storm"
    ]
    readonly property string iconPack: iconPacks.indexOf(o.iconPack) >= 0 ? o.iconPack : "default"

    function iconUrl(name) {
        return iconUrlFor(iconPack, name);
    }

    // Explicit pack, e.g. for icon-pack previews in the settings menu.
    // Absolute file:// URL so images never depend on how QML files themselves are served.
    function iconUrlFor(pack, name) {
        return "file://" + Quickshell.shellPath("assets/icons/" + pack + "/" + name + ".svg");
    }
}
