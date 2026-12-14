import QtQuick
import "../../services"
import "../../components"

// Icon + usage percentage from SystemStatsService. CpuBadge / RamBadge / GpuBadge only set
// `kind`. Turns urgent-colored at >= 90 %. Click → shared fixed-position menu in MonitorGroup.
PillBadge {
    id: root

    // ── Monitor badge contract (set by MonitorGroup) ────────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true
    property bool menuOpen: false
    signal toggleMenu()

    property string kind: "cpu"                  // cpu | ram | gpu
    property string _acquiredKind: ""

    readonly property real percent: kind === "cpu" ? SystemStatsService.cpu
                                  : kind === "ram" ? SystemStatsService.ram
                                  : SystemStatsService.gpu
    readonly property bool gpuOff: kind === "gpu" && (!SystemStatsService.gpuAvailable || SystemStatsService.gpuSleeping)

    icon: root.kind
    text: root.kind === "gpu" && !SystemStatsService.gpuAvailable ? "N/A"
        : root.kind === "gpu" && SystemStatsService.gpuSleeping ? "off"
        : Math.round(root.percent) + "%"
    // Room for "100%" so the badge doesn't jitter as the number changes.
    minWidth: Theme.iconSize + contentSpacing + hPadding * 2 + Math.ceil(pctMetrics.advanceWidth)
    fill: root.menuOpen ? Theme.accent
        : !root.gpuOff && root.percent >= 90 ? Theme.urgent
        : Theme.badgeFill

    TextMetrics {
        id: pctMetrics
        text: "100%"
        font.family: Theme.fontFamily
        font.pixelSize: root.fontSize
        font.weight: Theme.fontWeight
    }

    function _syncHold(nextKind) {
        if (root._acquiredKind === nextKind)
            return;
        if (root._acquiredKind !== "")
            SystemStatsService.release(root._acquiredKind);
        root._acquiredKind = nextKind;
        if (nextKind !== "")
            SystemStatsService.acquire(nextKind);
    }

    onKindChanged: {
        if (root._acquiredKind !== "")
            root._syncHold(root.kind);
    }

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            root.toggleMenu();
    }

    Component.onCompleted: root._syncHold(root.kind)
    Component.onDestruction: root._syncHold("")
}
