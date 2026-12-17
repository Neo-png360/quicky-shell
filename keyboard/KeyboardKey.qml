import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Single touch-friendly keycap for KeyboardWindow with press-and-hold auto-repeat
// and double-tap Shift -> CapsLock support.
Rectangle {
    id: key

    required property var spec
    property real keyHeight: Math.round(44 * Theme.fontScale)
    property bool compact: false

    readonly property bool isMod: !!spec.m
    readonly property bool isSpecial: !!spec.sp
    readonly property bool isAccent: !!spec.ac
    readonly property bool repeatable: !!spec.rp
    readonly property bool shifted: KeyboardService.shifted
    readonly property bool active: {
        const m = spec.m;
        if (m === "shift") return KeyboardService.shift || KeyboardService.capsLock;
        if (m === "caps") return KeyboardService.capsLock;
        if (m === "ctrl") return KeyboardService.ctrl;
        if (m === "alt") return KeyboardService.alt;
        if (m === "super") return KeyboardService.superKey;
        if (m === "layer") return KeyboardService.layer === "sym";
        return false;
    }
    readonly property string mainLabel: {
        if (spec.l !== undefined) return spec.l;
        return shifted && spec.s !== undefined ? spec.s : (spec.t ?? "");
    }
    readonly property string hintLabel: {
        if (compact || isSpecial || isMod || shifted) return "";
        const t = spec.t ?? "", s = spec.s ?? "";
        return (s !== "" && s !== t && s.toLowerCase() !== t.toLowerCase()) ? s : "";
    }

    property double _lastShiftTap: 0

    function _trigger() {
        const m = spec.m;
        if (m === "shift") {
            const now = Date.now();
            const isDouble = (now - key._lastShiftTap) < 340;
            key._lastShiftTap = isDouble ? 0 : now;
            KeyboardService.toggleShift(isDouble);
            return;
        }
        if (m === "layer") { KeyboardService.toggleLayer(); return; }
        if (m === "hide") { KeyboardService.hide(); return; }
        if (m) { KeyboardService.toggleModifier(m); return; }
        if (spec.k) { KeyboardService.sendKey(spec.k); return; }
        const out = key.shifted && spec.s !== undefined ? spec.s : (spec.t ?? "");
        if (out !== "") KeyboardService.sendText(out);
    }

    Layout.fillWidth: true
    Layout.preferredWidth: Math.round((spec.w || 1.0) * 100)
    Layout.preferredHeight: key.keyHeight
    radius: Math.max(6, Math.min(Theme.badgeRadius, 10))
    color: (area.pressed || key.active || key.isAccent)
        ? (area.pressed ? Theme.badgePressed : Theme.badgeFill)
        : key.isSpecial
            ? (area.containsMouse ? Theme.surfaceHover : Theme.cardBg)
            : (area.containsMouse ? Theme.surfaceHover : Theme.surface)
    border.width: Theme.thinBorderWidth
    border.color: (area.pressed || key.active || key.isAccent)
        ? Theme.badgeFill : Theme.border
    scale: area.pressed ? 0.93 : 1.0

    Behavior on color { enabled: Theme.animEnabled; ColorAnimation { duration: Theme.dur(70) } }
    Behavior on scale { enabled: Theme.animEnabled; NumberAnimation { duration: Theme.dur(70); easing.type: Theme.easing } }

    StyledText {
        visible: key.hintLabel !== ""
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 2
        anchors.rightMargin: 4
        text: key.hintLabel
        font.pixelSize: Math.max(8, Math.round(Theme.menuFontSizeSmall * 0.78))
        color: (area.pressed || key.active || key.isAccent) ? Qt.alpha(Theme.badgeFg, 0.7) : Theme.textFaint
    }

    StyledText {
        anchors.centerIn: parent
        text: key.mainLabel
        font.pixelSize: key.isSpecial
            ? Math.max(10, Math.round(Theme.menuFontSize * (key.compact ? 0.86 : 0.92)))
            : Math.round(Theme.menuFontSize * (key.compact ? 1.0 : 1.08))
        font.weight: (key.isSpecial || key.active || key.isAccent) ? Font.Bold : Font.Medium
        color: (area.pressed || key.active || key.isAccent) ? Theme.badgeFg : Theme.text
    }

    Timer {
        id: repeatDelay
        interval: 380
        onTriggered: if (area.pressed && key.repeatable) repeatTick.start()
    }

    Timer {
        id: repeatTick
        interval: 55
        repeat: true
        onTriggered: {
            if (area.pressed && key.repeatable) key._trigger();
            else repeatTick.stop();
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: !TouchService.tabletMode
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            key._trigger();
            if (key.repeatable) repeatDelay.restart();
        }
        onReleased: { repeatDelay.stop(); repeatTick.stop(); }
        onCanceled: { repeatDelay.stop(); repeatTick.stop(); }
    }
}
