import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Sun icon + backlight %. Left click → brightness menu, scroll → ±5 % (and the level meter
// under the window title). Hidden when there is no controllable backlight.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: BrightnessService.available   // SystemStatusGroup collapses the slot

    property real wheelAccumulator: 0

    icon: "brightness"
    text: Math.round(BrightnessService.brightness * 100) + "%"
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill
    minWidth: Theme.iconSize + root.contentSpacing + Math.ceil(widest.advanceWidth) + root.hPadding * 2

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    onScrolled: wheel => {
        root.wheelAccumulator += wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
        const steps = Math.trunc(root.wheelAccumulator / 120);
        if (steps === 0)
            return;
        root.wheelAccumulator -= steps * 120;
        BrightnessService.changeBrightness(steps * 0.05);
        OsdService.show("brightness", root.screenName);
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
        menuName: "brightness"
        screenName: root.screenName
        popup: Component {
            BrightnessMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
