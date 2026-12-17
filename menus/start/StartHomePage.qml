import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"
import "../../components"

// Start Menu home page: Cupcake mascot + fastfetch stats, live Time display card right below,
// compact Wi-Fi/Bluetooth toggles, comfortable Sound slider, and CPU/RAM/GPU row.
ColumnLayout {
    id: root

    property bool active: true
    property string screenName: ""
    signal openTab(string tabId)

    readonly property string soundIcon: AudioService.muted ? "speaker-mute"
        : AudioService.volume < 0.34 ? "speaker-low" : "speaker"

    component InfoRow: RowLayout {
        property string k: ""
        property string v: ""
        visible: v !== ""
        Layout.fillWidth: true
        spacing: Math.round(8 * Theme.fontScale)

        StyledText {
            text: k
            color: Theme.badgeFill
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.preferredWidth: Math.round(62 * Theme.fontScale)
        }
        StyledText {
            text: v
            font.pixelSize: Theme.menuFontSizeSmall
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    spacing: Theme.menuSpacing

    // ── Row 1: Unified Cupcake mascot + Fastfetch system info card ─
    MenuCard {
        pad: Math.round(Theme.menuPadding * 0.85)
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuPadding * 1.0)

            Item {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Math.round(98 * Theme.fontScale)
                Layout.preferredHeight: Math.round(98 * Theme.fontScale)

                Image {
                    id: mascotImg
                    property real hoverRot: mascotArea.containsMouse ? -5 : 0
                    property real wiggleRot: 0

                    anchors.fill: parent
                    source: "file://" + encodeURI(Quickshell.shellPath("assets/mascot-cupcake.png")).replace(/#/g, "%23").replace(/\?/g, "%3F")
                    sourceSize.width: Math.min(256, Math.round(98 * Theme.fontScale * 2))
                    sourceSize.height: sourceSize.width
                    cache: false
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                    scale: mascotArea.pressed ? 0.92 : mascotArea.containsMouse ? 1.08 : 1.0
                    rotation: hoverRot + wiggleRot

                    Behavior on scale { NumberAnimation { duration: Theme.durNormal; easing.type: Easing.OutBack } }
                    Behavior on hoverRot { NumberAnimation { duration: Theme.durNormal; easing.type: Easing.OutBack } }

                    SequentialAnimation {
                        id: mascotWiggle
                        NumberAnimation { target: mascotImg; property: "wiggleRot"; to: 10; duration: Theme.dur(85); easing.type: Easing.OutQuad }
                        NumberAnimation { target: mascotImg; property: "wiggleRot"; to: -8; duration: Theme.dur(105); easing.type: Easing.InOutQuad }
                        NumberAnimation { target: mascotImg; property: "wiggleRot"; to: 0; duration: Theme.dur(120); easing.type: Easing.OutBack }
                    }
                }

                MouseArea {
                    id: mascotArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (Theme.animEnabled) mascotWiggle.restart()
                }
            }

            Rectangle {
                Layout.fillHeight: true; implicitWidth: 1
                Layout.topMargin: Math.round(4 * Theme.fontScale); Layout.bottomMargin: Layout.topMargin
                color: Theme.border; opacity: 0.65
            }

            ColumnLayout {
                Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter
                spacing: Math.round(4 * Theme.fontScale)

                StyledText {
                    Layout.fillWidth: true; elide: Text.ElideRight
                    text: SystemInfoService.userHost || "#quicky"
                    color: Theme.badgeFill; font.pixelSize: Theme.menuFontSizeLarge; font.weight: Font.Bold
                }
                InfoRow { k: "OS"; v: SystemInfoService.os }
                InfoRow { k: "Kernel"; v: SystemInfoService.kernel }
                InfoRow { k: "WM"; v: SystemInfoService.wm }
                InfoRow { k: "Packages"; v: SystemInfoService.packages }
                InfoRow { k: "Uptime"; v: SystemInfoService.uptime }
            }
        }
    }

    // ── Row 2: Live Time & Date card (right under Cupcake & Fastfetch)
    StartTimeCard {
        screenName: root.screenName
    }

    // ── Row 3: Compact 2x2 quick-toggle grid ────────────────────
    StartQuickToggles {
        screenName: root.screenName
        onOpenNetwork: root.openTab("wifi")
    }

    // ── Row 4: Comfortable Sound slider card ────────────────────
    MenuCard {
        pad: Math.round(Theme.menuPadding * 1.1)
        spacing: Math.round(Theme.menuSpacing * 0.8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.7)

            ThemedIcon {
                name: root.soundIcon
                size: Theme.menuIconSize
                color: Theme.badgeFill
                scale: muteArea.pressed ? 0.86 : muteArea.containsMouse ? 1.14 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

                MouseArea {
                    id: muteArea
                    anchors.fill: parent
                    enabled: !AudioService.live || AudioService.backend !== "none"
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioService.toggleMute()
                }
            }
            StyledText {
                text: "Sound"
                font.weight: Font.Bold
                Layout.fillWidth: true
            }
            StyledText {
                text: AudioService.muted ? "Muted" : Math.round(AudioService.volume * 100) + "%"
                dim: AudioService.muted
                font.pixelSize: Theme.menuFontSizeSmall
            }
            ThemedIcon {
                name: "chevron-right"
                size: Math.round(Theme.menuIconSize * 0.85)
                color: soundMoreArea.containsMouse ? Theme.text : Theme.textDim
                transform: Translate {
                    x: soundMoreArea.containsMouse ? 3 : 0
                    Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }
                }

                MouseArea {
                    id: soundMoreArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openTab("sound")
                }
            }
        }

        ThemedSlider {
            Layout.fillWidth: true
            enabled: !AudioService.live || AudioService.backend !== "none"
            from: 0; to: 100; stepSize: 1
            wheelEnabled: true
            value: AudioService.volume * 100
            onMoved: v => AudioService.setVolume(v / 100)
        }
    }

    // ── Row 5: Side-by-side Brightness & Keyboard Backlight ─────
    StartBrightnessSliders {}

    // ── Row 6: Bottom CPU / RAM / GPU stat cards ────────────────
    StartStatsRow { active: root.active }
}
