import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Icon + usage percentage from SystemStatsService. CpuBadge / RamBadge / GpuBadge only set
// `kind`. Turns urgent-colored at >= 90 %. Click → system monitor menu.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    property string kind: "cpu"                  // cpu | ram | gpu (also icon + menu name)

    readonly property real percent: kind === "cpu" ? SystemStatsService.cpu
                                  : kind === "ram" ? SystemStatsService.ram
                                  : SystemStatsService.gpu
    readonly property bool gpuOff: kind === "gpu" && (!SystemStatsService.gpuAvailable || SystemStatsService.gpuSleeping)

    icon: root.kind
    text: root.kind === "gpu" && !SystemStatsService.gpuAvailable ? "N/A"
        : root.kind === "gpu" && SystemStatsService.gpuSleeping ? "off"
        : Math.round(root.percent) + "%"
    // Room for "100%" so the badge doesn't jitter as the number changes.
    minWidth: Theme.iconSize + contentSpacing + hPadding * 2 + Math.round(Theme.fontSize * 2.5)
    fill: menu.isOpen ? Theme.accent
        : !root.gpuOff && root.percent >= 90 ? Theme.urgent
        : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    Component.onCompleted: SystemStatsService.acquire(root.kind)
    Component.onDestruction: SystemStatsService.release(root.kind)

    LazyMenu {
        id: menu
        menuName: root.kind
        screenName: root.screenName
        popup: Component {
            SystemStatsMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
