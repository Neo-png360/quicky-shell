import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../services"
import "../../components"

// Card 1 of SpotifyMenu: top pill + compact volume slider + Spotify logo, album cover, metadata.
MenuCard {
    id: root

    property bool active: false

    readonly property real artSize: Math.round(88 * Theme.fontScale)
    readonly property string artSource: SpotifyService.artUrl || (SpotifyService.player?.trackArtUrl ?? "")

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * Theme.fontScale)

        Rectangle {
            implicitWidth: badgeRow.implicitWidth + Math.round(16 * Theme.fontScale)
            implicitHeight: Math.round(26 * Theme.fontScale)
            radius: implicitHeight / 2
            color: Theme.surface

            RowLayout {
                id: badgeRow
                anchors.centerIn: parent
                spacing: Math.round(6 * Theme.fontScale)

                Rectangle {
                    implicitWidth: Math.round(6 * Theme.fontScale)
                    implicitHeight: implicitWidth
                    radius: implicitWidth / 2
                    color: SpotifyService.isPlaying ? Theme.badgeFill : Theme.textFaint
                }
                StyledText {
                    text: "Spotify"
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }

        Item { Layout.fillWidth: true }

        SpotifyVolumePill {
            visible: SpotifyService.volumeSupported
            value: SpotifyService.volume
            onMoved: v => SpotifyService.setVolume(v)
        }

        ThemedIcon {
            name: "spotify"
            size: Math.round(20 * Theme.fontScale)
            color: Theme.badgeFill
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        Item {
            Layout.preferredWidth: root.artSize
            Layout.preferredHeight: root.artSize

            ClippingRectangle {
                id: vinyl
                anchors.fill: parent
                radius: width / 2
                color: Theme.surface

                ThemedIcon {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    name: "spotify"
                    size: Math.round(root.artSize * 0.42)
                    color: Theme.textFaint
                }

                Image {
                    id: art
                    anchors.fill: parent
                    visible: status === Image.Ready
                    source: root.active ? root.artSource : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    mipmap: true
                    sourceSize.width: root.artSize * 2
                    sourceSize.height: root.artSize * 2
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: Theme.thinBorderWidth
                    border.color: Theme.border
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(16, Math.round(root.artSize * 0.24))
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.border
                    opacity: 0.5
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(8, Math.round(root.artSize * 0.12))
                    height: width
                    radius: width / 2
                    color: Theme.cardBg
                    border.width: 1
                    border.color: Theme.border
                }
            }

            FrameAnimation {
                running: root.active && SpotifyService.isPlaying && Theme.animEnabled
                onTriggered: vinyl.rotation = (vinyl.rotation + frameTime * 36.0) % 360.0
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            StyledText {
                Layout.fillWidth: true
                text: SpotifyService.title || "Unknown title"
                font.pixelSize: Theme.menuFontSizeLarge
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: SpotifyService.artist ?? ""
                dim: true
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: SpotifyService.album ?? ""
                color: Theme.textFaint
                font.pixelSize: Theme.menuFontSizeSmall
            }
        }
    }
}
