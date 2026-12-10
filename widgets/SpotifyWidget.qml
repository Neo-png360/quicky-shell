import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "../menus/spotify"

// Desktop Spotify widget matching the 3-card Spotify floating menu, with a taller Cava visualizer.
// Interactive when locked (buttons/scrubber/volume stay clickable via LockedWidgetWindow).
Item {
    id: root

    // Standard desktop widget contract (injected by DraggableWidgetFrame / LockedWidgetWindow).
    property var widgetData: ({})
    property string screenName: ""
    property real widgetScale: 1.0
    property bool editing: false

    property bool _holding: false
    readonly property real baseWidth: Math.round(350 * Theme.fontScale)

    function _syncHold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        SpotifyService.setMenuOpen(on);
    }

    implicitWidth: Math.max(1, Math.round(panel.width * root.widgetScale))
    implicitHeight: Math.max(1, Math.round(panel.implicitHeight * root.widgetScale))

    Component.onCompleted: root._syncHold(true)
    Component.onDestruction: root._syncHold(false)

    Rectangle {
        id: panel

        width: root.baseWidth
        implicitHeight: col.implicitHeight + Theme.menuPadding * 2
        height: implicitHeight
        radius: Theme.menuRadius
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        transformOrigin: Item.TopLeft
        scale: root.widgetScale

        Behavior on color { ColorAnimation { duration: Theme.durNormal } }

        FrostSheen { strength: Theme.menuFrostStrength }

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.menuPadding
            spacing: Theme.menuSpacing

            MenuCard {
                visible: !SpotifyService.available

                ThemedIcon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "spotify"
                    size: Theme.menuIconSize * 2
                    color: Theme.textFaint
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Spotify is not running"
                    dim: true
                }
            }

            SpotifyTrackCard {
                visible: SpotifyService.available
                active: true
            }

            SpotifyControlsCard {
                visible: SpotifyService.available
            }

            CavaVisualizer {
                visible: SpotifyService.available
                active: SpotifyService.available
                barHeight: Math.round(76 * Theme.fontScale)
            }
        }
    }
}
