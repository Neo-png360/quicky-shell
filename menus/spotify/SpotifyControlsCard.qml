import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Card 2 of SpotifyMenu: playtime scrubber, elapsed/total timestamps, and transport controls.
MenuCard {
    id: root

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        const s = total % 60;
        return Math.floor(total / 60) + ":" + (s < 10 ? "0" : "") + s;
    }

    component TransportButton: Rectangle {
        id: btn
        property string icon: ""
        signal clicked()

        implicitWidth: Math.round(36 * Theme.fontScale)
        implicitHeight: implicitWidth
        radius: implicitHeight / 2
        color: btnArea.pressed ? Qt.alpha(Theme.text, 0.16)
             : btnArea.containsMouse ? Qt.alpha(Theme.text, 0.08) : "transparent"
        opacity: btn.enabled ? 1.0 : 0.4
        scale: btnArea.pressed ? 0.92 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

        ThemedIcon {
            anchors.centerIn: parent
            name: btn.icon
            size: Math.round(20 * Theme.fontScale)
            color: Theme.text
        }
        MouseArea {
            id: btnArea
            anchors.fill: parent
            enabled: btn.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    spacing: Math.round(Theme.menuSpacing * 0.8)

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        ThemedSlider {
            id: scrubber
            Layout.fillWidth: true
            from: 0
            to: Math.max(0, SpotifyService.length)
            value: SpotifyService.position
            enabled: SpotifyService.canSeek && SpotifyService.length > 0
            onReleased: v => SpotifyService.seek(v)
        }

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: root.formatTime(scrubber.shownValue)
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
            }
            StyledText {
                text: root.formatTime(SpotifyService.length)
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Math.round(Theme.menuSpacing * 2)

        TransportButton {
            icon: "prev"
            enabled: SpotifyService.canGoPrevious
            onClicked: SpotifyService.previous()
        }

        Rectangle {
            id: playBtn
            implicitWidth: Math.round(46 * Theme.fontScale)
            implicitHeight: implicitWidth
            radius: implicitHeight / 2
            color: playArea.pressed ? Qt.darker(Theme.capsule, 1.15)
                 : playArea.containsMouse ? Qt.lighter(Theme.capsule, 1.08) : Theme.capsule
            opacity: SpotifyService.canTogglePlaying ? 1.0 : 0.45
            scale: playArea.pressed ? 0.93 : playArea.containsMouse ? 1.04 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

            ThemedIcon {
                anchors.centerIn: parent
                name: SpotifyService.isPlaying ? "pause" : "play"
                size: Math.round(20 * Theme.fontScale)
                color: Theme.capsuleFg
            }
            MouseArea {
                id: playArea
                anchors.fill: parent
                enabled: SpotifyService.canTogglePlaying
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SpotifyService.togglePlaying()
            }
        }

        TransportButton {
            icon: "next"
            enabled: SpotifyService.canGoNext
            onClicked: SpotifyService.next()
        }
    }
}
