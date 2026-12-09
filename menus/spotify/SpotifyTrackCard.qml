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

        ClippingRectangle {
            Layout.preferredWidth: root.artSize
            Layout.preferredHeight: root.artSize
            radius: Math.max(8, Theme.badgeRadius)
            color: Theme.surface

            ThemedIcon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                name: "spotify"
                size: Math.round(root.artSize * 0.45)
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
                sourceSize.width: root.artSize * 2
                sourceSize.height: root.artSize * 2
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
