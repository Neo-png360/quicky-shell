import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

// Volume / brightness meter that drops in under `anchorItem` (the window-title island)
// while OsdService is active for this screen. Its own overlay layer surface: click-through,
// never grabs input, never resizes or covers the bar window.
PanelWindow {
    id: osd

    property Item anchorItem: null
    property var barWindow: null
    property string screenName: ""

    readonly property bool wanted: OsdService.active && OsdService.screenName === osd.screenName
                                   && osd.anchorItem !== null && osd.anchorItem.visible
    readonly property string kind: OsdService.kind !== "" ? OsdService.kind : _lastKind
    readonly property real level: kind === "brightness" ? BrightnessService.brightness : AudioService.volume
    readonly property bool muted: kind === "volume" && AudioService.muted
    readonly property string glyph: kind === "brightness" ? "brightness"
                                  : muted || level <= 0 ? "speaker-mute"
                                  : level < 0.35 ? "speaker-low" : "speaker"
    property string _lastKind: "volume"
    property real _anchorCenter: 0

    function _place() {
        if (osd.anchorItem)
            osd._anchorCenter = osd.anchorItem.mapToItem(null, osd.anchorItem.width / 2, 0).x;
    }

    screen: osd.barWindow?.screen ?? null
    anchors.top: true
    anchors.left: true
    margins.top: Theme.edgeMargin + Theme.barHeight + Theme.menuGap
    margins.left: Math.max(0, Math.round(osd._anchorCenter - osd.implicitWidth / 2))
    implicitWidth: Math.round(240 * Theme.fontScale)
    implicitHeight: Math.round(Theme.menuRowHeight * 1.2)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"

    onWantedChanged: {
        if (osd.wanted) {
            osd._lastKind = OsdService.kind;
            osd._place();
            fadeOut.stop();
            osd.visible = true;
            card.shown = true;
        } else {
            card.shown = false;
            fadeOut.restart();
        }
    }

    Timer {
        id: fadeOut
        interval: Theme.durNormal + 20
        onTriggered: {
            if (!osd.wanted)
                osd.visible = false;
        }
    }

    Rectangle {
        id: card

        property bool shown: false

        anchors.fill: parent
        radius: Theme.menuRadius
        color: Theme.menuBg
        border.width: Theme.borderWidth
        border.color: Theme.border
        opacity: shown ? 1 : 0

        transform: Translate {
            y: card.shown ? 0 : -8
            Behavior on y {
                NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
            }
        }

        Behavior on opacity {
            NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.menuPadding
            anchors.rightMargin: Theme.menuPadding
            spacing: Theme.menuSpacing

            ThemedIcon {
                name: osd.glyph
                color: Theme.text
                size: Theme.menuIconSize
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(4, Math.round(6 * Theme.fontScale))
                radius: height / 2
                color: Theme.surface

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, osd.level))
                    height: parent.height
                    radius: height / 2
                    color: osd.muted ? Theme.textFaint : Theme.badgeFill

                    Behavior on width {
                        NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
                    }
                }
            }

            StyledText {
                Layout.preferredWidth: Math.ceil(widest.advanceWidth)
                horizontalAlignment: Text.AlignRight
                text: osd.muted ? "muted" : Math.round(osd.level * 100) + "%"
                font.weight: Font.Bold
            }
        }

        TextMetrics {
            id: widest
            text: "muted"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.menuFontSize
            font.weight: Font.Bold
        }
    }
}
