import QtQuick
import "../../services"

// Memory usage % + used/total GB (see StatBadge).
StatBadge {
    id: root

    kind: "ram"
    text: SystemStatsService.ramTotalGiB > 0
        ? Math.round(root.percent) + "% · "
          + SystemStatsService.ramUsedGiB.toFixed(1) + "/"
          + SystemStatsService.ramTotalGiB.toFixed(1) + " GB"
        : Math.round(root.percent) + "%"
    minWidth: Theme.iconSize + root.contentSpacing + root.hPadding * 2 + Math.ceil(sample.advanceWidth)

    TextMetrics {
        id: sample
        text: SystemStatsService.ramTotalGiB > 0
            ? "99% · " + (SystemStatsService.ramTotalGiB >= 10 ? "99.9/" : "9.9/")
              + SystemStatsService.ramTotalGiB.toFixed(1) + " GB"
            : "100%"
        font.family: Theme.fontFamily
        font.pixelSize: root.fontSize
        font.weight: Theme.fontWeight
    }
}
