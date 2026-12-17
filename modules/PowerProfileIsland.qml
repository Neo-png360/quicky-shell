import QtQuick
import "../services"
import "../components"
import "../menus"

// Floating bar island displaying the active power profile (Efficient / Balanced / Performance).
// Auto-hides when neither tlp-pd nor power-profiles-daemon is available.
// Left-click opens the selector menu; right-click or scroll wheel cycles profiles.
IslandContainer {
    id: root

    property real _wheelAcc: 0

    shown: PowerProfileService.available
    Component.onCompleted: if (!PowerProfileService.available) PowerProfileService.refresh()

    PillBadge {
        id: btn
        icon: PowerProfileService.icon
        text: PowerProfileService.profile === "power-saver" ? "Efficient"
            : (PowerProfileService.shortLabels[PowerProfileService.profile] ?? "")
        fill: menu.isOpen ? Theme.accent : Theme.badgeFill

        onClicked: event => {
            if (event.button === Qt.LeftButton)
                menu.toggle();
            else if (event.button === Qt.RightButton)
                PowerProfileService.cycle();
        }

        onScrolled: wheel => {
            root._wheelAcc += wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            if (Math.abs(root._wheelAcc) < 120)
                return;
            const steps = Math.trunc(root._wheelAcc / 120);
            root._wheelAcc -= steps * 120;
            const list = PowerProfileService.profiles;
            const n = list.length;
            if (n > 0) {
                const cur = Math.max(0, list.indexOf(PowerProfileService.profile));
                PowerProfileService.set(list[(cur + (steps > 0 ? 1 : -1) + n) % n]);
            }
        }
    }

    LazyMenu {
        id: menu
        menuName: "powerProfile"
        screenName: root.screenName
        popup: Component {
            PowerProfileMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: btn
                barWindow: root.barWindow
                align: Qt.AlignRight
            }
        }
    }
}
