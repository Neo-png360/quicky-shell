import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "spotify"

// Reworked 3-card Spotify now-playing panel (permanently horizontally centered below the bar):
//   Card 1: SpotifyTrackCard (top pill, volume pill, Spotify logo, album cover, track metadata)
//   Card 2: SpotifyControlsCard (playtime scrubber, timestamps, transport controls)
//   Card 3: CavaVisualizer (live Cava audio spectrum at bottom)
DropdownPopup {
    id: root

    property bool _holding: false

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        SpotifyService.setMenuOpen(on);
    }

    panelWidth: Math.round(350 * Theme.fontScale)
    centerX: true
    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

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
        active: root.isOpen || root.visible
    }

    SpotifyControlsCard {
        visible: SpotifyService.available
    }

    CavaVisualizer {
        visible: SpotifyService.available
        active: SpotifyService.available && root.isOpen
    }
}
