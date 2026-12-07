import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "../menus"

// Spotify island: logo + current song title (click opens SpotifyMenu, anchored to the whole
// island), previous, a round play/pause button, next. Dimmed and inert while Spotify is closed.
IslandContainer {
    id: root

    readonly property bool available: SpotifyService.available
    readonly property string trackTitle: root.available ? SpotifyService.title : ""

    shown: !(ConfigService.options.spotifyHideWhenClosed && !SpotifyService.available)

    // Transparent icon button with a subtle hover/press plate.
    component IconButton: Rectangle {
        id: btn

        property string icon: ""
        property color iconColor: btn.enabled ? Theme.text : Theme.textFaint
        property real iconSize: Theme.iconSize
        readonly property alias hovered: btnArea.containsMouse
        readonly property alias pressed: btnArea.pressed

        signal clicked(var mouse)

        implicitWidth: Math.round(Theme.badgeHeight * 0.8)
        implicitHeight: Theme.badgeHeight
        radius: Theme.badgeRadius
        color: btnArea.pressed ? Qt.alpha(Theme.text, 0.18)
             : btnArea.containsMouse ? Qt.alpha(Theme.text, 0.1)
             : Qt.alpha(Theme.text, 0)
        scale: btnArea.pressed ? 0.9 : 1.0

        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
        }
        Behavior on iconColor {
            ColorAnimation { duration: Theme.durFast }
        }

        ThemedIcon {
            anchors.centerIn: parent
            name: btn.icon
            color: btn.iconColor
            size: btn.iconSize
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            enabled: btn.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: event => btn.clicked(event)
        }
    }

    RowLayout {
        spacing: Theme.badgeSpacing
        opacity: root.available ? 1.0 : 0.45

        Behavior on opacity {
            NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
        }

        IconButton {
            id: logo
            icon: "spotify"
            implicitWidth: Theme.badgeHeight
            iconSize: Math.round(Theme.badgeHeight * 0.82)
            iconColor: menu.isOpen ? Theme.accent : logo.hovered ? Theme.badgeHover : Theme.badgeFill
            onClicked: event => {
                if (event.button === Qt.LeftButton)
                    menu.toggle();
            }
        }

        StyledText {
            visible: root.trackTitle !== ""
            text: root.trackTitle
            color: titleMouse.containsMouse ? Theme.accent : Theme.text
            font.pixelSize: Theme.fontSize
            font.weight: Theme.fontWeight
            elide: Text.ElideRight
            Layout.maximumWidth: Math.round(180 * Theme.fontScale)
            Layout.rightMargin: Math.round(Theme.badgeSpacing * 0.5)

            Behavior on color {
                ColorAnimation { duration: Theme.durFast }
            }

            MouseArea {
                id: titleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    if (event.button === Qt.LeftButton)
                        menu.toggle();
                }
            }
        }

        IconButton {
            icon: "prev"
            enabled: root.available && SpotifyService.canGoPrevious
            iconColor: enabled || !root.available ? Theme.text : Theme.textFaint
            onClicked: SpotifyService.previous()
        }

        Rectangle {
            id: capsule

            enabled: root.available && SpotifyService.canTogglePlaying
            implicitWidth: Theme.badgeHeight
            implicitHeight: Theme.badgeHeight
            radius: width / 2
            color: capsuleArea.pressed ? Qt.darker(Theme.capsule, 1.15)
                 : capsuleArea.containsMouse ? Qt.lighter(Theme.capsule, 1.1)
                 : Theme.capsule
            // The whole row is already dimmed while Spotify is closed: don't dim twice.
            opacity: capsule.enabled || !root.available ? 1.0 : 0.5
            scale: capsuleArea.pressed ? 0.92 : capsuleArea.containsMouse ? 1.05 : 1.0

            Behavior on color {
                ColorAnimation { duration: Theme.durFast }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
            }

            ThemedIcon {
                anchors.centerIn: parent
                name: SpotifyService.isPlaying ? "pause" : "play"
                color: Theme.capsuleFg
                size: Math.round(Theme.iconSize * 0.8)
            }

            MouseArea {
                id: capsuleArea
                anchors.fill: parent
                enabled: capsule.enabled
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SpotifyService.togglePlaying()
            }
        }

        IconButton {
            icon: "next"
            enabled: root.available && SpotifyService.canGoNext
            iconColor: enabled || !root.available ? Theme.text : Theme.textFaint
            onClicked: SpotifyService.next()
        }
    }

    LazyMenu {
        id: menu
        menuName: "spotify"
        screenName: root.screenName
        popup: Component {
            SpotifyMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
                topOffset: Theme.menuGap        // anchored to the whole island, not a badge
            }
        }
    }
}
