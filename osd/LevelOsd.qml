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
    margins.top: Theme.barOuterHeight + Theme.menuGap
    margins.left: Math.max(0, Math.round(osd._anchorCenter - osd.implicitWidth / 2))
    implicitWidth: Math.round(240 * Theme.fontScale)
    implicitHeight: Math.round(Theme.menuRowHeight * 1.2)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    BackgroundEffect.blurRegion: Theme.menuFrosted && osd.visible ? blurRegion : null

    Region {
        id: blurRegion
        item: card
    }

    signal closed()

    function _syncWanted() {
        if (osd.wanted) {
            osd._lastKind = OsdService.kind;
            osd._place();
            closeAnim.stop();
            osd.visible = true;
            if (Theme.animEnabled) {
                openAnim.restart();
            } else {
                openAnim.stop();
                card.openProgress = 1;
            }
        } else {
            openAnim.stop();
            if (Theme.animEnabled && osd.visible) {
                closeAnim.restart();
            } else {
                closeAnim.stop();
                card.openProgress = 0;
                osd.visible = false;
                osd.closed();
            }
        }
    }

    Component.onCompleted: if (osd.wanted) osd._syncWanted()
    onWantedChanged: osd._syncWanted()

    NumberAnimation {
        id: openAnim
        target: card
        property: "openProgress"
        to: 1
        duration: Theme.durNormal
        easing.type: Theme.easing
    }

    NumberAnimation {
        id: closeAnim
        target: card
        property: "openProgress"
        to: 0
        duration: Theme.durFast
        easing.type: Easing.InCubic
        onFinished: {
            if (!osd.wanted) {
                osd.visible = false;
                osd.closed();
            }
        }
    }

    Rectangle {
        id: card

        property real openProgress: 0

        anchors.fill: parent
        radius: Theme.menuRadius
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        opacity: openProgress
        scale: 0.96 + 0.04 * openProgress
        transformOrigin: Item.Top
        layer.enabled: openProgress > 0 && openProgress < 1

        transform: Translate {
            y: (1 - card.openProgress) * -8
        }

        FrostSheen { strength: Theme.menuFrostStrength }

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
                implicitHeight: Math.max(6, Math.min(Math.round(16 * Theme.fontScale), Math.round(Theme.sliderThickness * 0.72 * Theme.fontScale)))
                radius: height / 2
                color: Theme.surfaceHover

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
