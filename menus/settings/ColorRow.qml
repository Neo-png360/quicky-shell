import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// One editable theme color: label, swatch and hex field. Clicking the swatch asks the
// parent to expand an inline HSV picker (bind `expanded`, flip it in onToggleRequested).
// The picker previews live while dragging and commits via ConfigService.setColor on release.
ColumnLayout {
    id: root

    property string configKey: ""                 // e.g. "colorAccent"
    property string label: ""
    property bool expanded: false
    signal toggleRequested()

    readonly property string current: ConfigService.options[configKey] ?? ""
    readonly property color currentColor: current !== "" ? current : Theme.text

    // Picker state (0..1). Kept locally so hue/saturation survive grey or black values.
    property real hue: 0
    property real sat: 0
    property real val: 0
    property real alpha: 1
    readonly property color preview: Qt.hsva(hue, sat, val, alpha)

    function hexOf(c, forceAlpha) {
        const ch = x => Math.round(x * 255).toString(16).padStart(2, "0");
        const includeAlpha = forceAlpha !== undefined
            ? forceAlpha
            : (root.current.replace(/^#/, "").length === 8 || c.a < 0.999);
        return ("#" + (includeAlpha ? ch(c.a) : "") + ch(c.r) + ch(c.g) + ch(c.b)).toUpperCase();
    }

    // Pull H/S/V/A from the stored color unless it is the one the picker just produced.
    function syncPicker() {
        if (hexOf(preview, true) === hexOf(currentColor, true))
            return;
        hue = Math.max(0, currentColor.hsvHue);   // -1 for achromatic colors
        sat = currentColor.hsvSaturation;
        val = currentColor.hsvValue;
        alpha = currentColor.a;
    }

    // Skip no-op writes: setColor would still flip the preset to "Custom".
    function apply(hex) {
        if (hex.toUpperCase() !== current.toUpperCase())
            ConfigService.setColor(configKey, hex);
    }

    onCurrentColorChanged: syncPicker()
    Component.onCompleted: syncPicker()

    spacing: 6
    Layout.fillWidth: true

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        StyledText {
            text: root.label
            Layout.fillWidth: true
        }

        Rectangle {
            implicitWidth: Math.round(30 * Theme.fontScale)
            implicitHeight: Math.round(22 * Theme.fontScale)
            radius: Math.max(3, Math.round(Theme.badgeRadius / 2))
            color: root.currentColor
            border.width: root.expanded ? 2 : 1
            border.color: root.expanded ? Theme.accent : Theme.textFaint
            scale: swatchMouse.pressed ? 0.94 : swatchMouse.containsMouse ? 1.08 : 1.0

            Behavior on scale {
                NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
            }

            MouseArea {
                id: swatchMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleRequested()
            }
        }

        SettingsTextField {
            Layout.fillWidth: false
            fieldWidth: Math.round(96 * Theme.fontScale)
            text: root.current
            validator: RegularExpressionValidator {
                regularExpression: /^#?([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/
            }
            onCommitted: t => root.apply(t.startsWith("#") ? t : "#" + t)
        }
    }

    // ── Inline HSV picker (loaded only while expanded) ──────────
    Loader {
        active: root.expanded
        visible: active
        Layout.fillWidth: true

        sourceComponent: Rectangle {
            implicitHeight: picker.implicitHeight + Theme.menuPadding
            radius: Theme.badgeRadius
            color: Theme.surface

            ColumnLayout {
                id: picker
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Math.round(Theme.menuPadding / 2)
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.menuSpacing

                    Rectangle {
                        implicitWidth: Math.round(44 * Theme.fontScale)
                        implicitHeight: Math.round(22 * Theme.fontScale)
                        radius: Math.max(3, Math.round(Theme.badgeRadius / 2))
                        color: root.preview
                        border.width: 1
                        border.color: Theme.textFaint
                    }
                    StyledText {
                        text: root.hexOf(root.preview)
                        font.pixelSize: Theme.menuFontSizeSmall
                    }
                    StyledText {
                        dim: true
                        text: "release to apply"
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: Theme.menuFontSizeSmall
                        Layout.fillWidth: true
                    }
                }

                Repeater {
                    model: [
                        { prop: "hue", label: "H" },
                        { prop: "sat", label: "S" },
                        { prop: "val", label: "V" }
                    ]

                    delegate: RowLayout {
                        id: channel
                        required property var modelData

                        Layout.fillWidth: true
                        spacing: Theme.menuSpacing

                        StyledText {
                            dim: true
                            text: channel.modelData.label
                            font.pixelSize: Theme.menuFontSizeSmall
                            font.weight: Font.Bold
                            Layout.preferredWidth: Math.round(14 * Theme.fontScale)
                        }
                        ThemedSlider {
                            from: 0
                            to: 1
                            value: root[channel.modelData.prop]
                            fillColor: channel.modelData.prop === "hue" ? Qt.hsva(root.hue, 1, 1, 1) : root.preview
                            onMoved: v => root[channel.modelData.prop] = v
                            onReleased: root.apply(root.hexOf(root.preview))
                        }
                    }
                }
            }
        }
    }
}
