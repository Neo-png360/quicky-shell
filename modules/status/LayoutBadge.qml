import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Keyboard layout label (e.g. "ENG"). Click → layout menu, scroll → cycle layouts.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    property real wheelAccumulator: 0

    text: LayoutService.currentLabel ?? ""
    minWidth: Theme.badgeHeight
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    // Wheel down → next layout, wheel up → previous (one step per notch).
    onScrolled: wheel => {
        root.wheelAccumulator += wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
        if (Math.abs(root.wheelAccumulator) < 120)
            return;
        const backwards = root.wheelAccumulator > 0;
        root.wheelAccumulator %= 120;
        const n = LayoutService.layouts?.length ?? 0;
        if (backwards && n > 0) {
            const cur = LayoutService.currentIndex >= 0 ? LayoutService.currentIndex : 0;
            LayoutService.switchTo((cur - 1 + n) % n);
        } else {
            LayoutService.next();
        }
    }

    LazyMenu {
        id: menu
        menuName: "layout"
        screenName: root.screenName
        popup: Component {
            LayoutMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
