import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Speaker icon + volume %. Left click → volume menu, middle click → mute, scroll → ±5 %
// (also flashes the volume meter under the window-title island, see osd/LevelOsd.qml).
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    readonly property real volume: AudioService.volume ?? 0
    readonly property int percent: Math.round(root.volume * 100)
    readonly property bool silent: AudioService.muted || root.percent <= 0
    property real wheelAccumulator: 0

    icon: root.silent ? "speaker-mute" : root.volume < 0.35 ? "speaker-low" : "speaker"
    text: root.percent + "%"
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill
    // Reserve room for "100%" so the island doesn't jitter while scrolling.
    minWidth: Theme.iconSize + root.contentSpacing + Math.ceil(widest.advanceWidth) + root.hPadding * 2

    onClicked: event => {
        if (event.button === Qt.LeftButton) {
            menu.toggle();
        } else if (event.button === Qt.MiddleButton) {
            AudioService.toggleMute();
            OsdService.show("volume", root.screenName);
        }
    }

    onScrolled: wheel => {
        root.wheelAccumulator += wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
        const steps = Math.trunc(root.wheelAccumulator / 120);
        if (steps === 0)
            return;
        root.wheelAccumulator -= steps * 120;
        AudioService.changeVolume(steps * 0.05);
        OsdService.show("volume", root.screenName);   // level meter under the window title
    }

    TextMetrics {
        id: widest
        text: "100%"
        font.family: Theme.fontFamily
        font.pixelSize: root.fontSize
        font.weight: Theme.fontWeight
    }

    LazyMenu {
        id: menu
        menuName: "volume"
        screenName: root.screenName
        popup: Component {
            VolumeMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
