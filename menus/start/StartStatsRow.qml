import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Bottom 3-column live system monitor cards (CPU, RAM, GPU) on the Start Menu home page.
RowLayout {
    id: root

    property bool active: true

    component StatCard: MenuCard {
        id: card
        property string icon: ""
        property string title: ""
        property string value: ""
        property string detail: ""
        property real fraction: 0

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        pad: Math.round(Theme.menuPadding * 0.75)
        spacing: Math.round(6 * Theme.fontScale)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * Theme.fontScale)

            ThemedIcon {
                name: card.icon
                size: Math.round(Theme.menuIconSize * 0.9)
                color: Theme.badgeFill
            }
            StyledText {
                text: card.title
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
                Layout.fillWidth: true
            }
            StyledText {
                text: card.value
                font.weight: Font.Bold
                color: card.fraction >= 0.9 ? Theme.urgent : Theme.text
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(4, Math.round(5 * Theme.fontScale))
            radius: height / 2
            color: Theme.surfaceHover

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, card.fraction))
                height: parent.height
                radius: height / 2
                color: card.fraction >= 0.9 ? Theme.urgent : Theme.badgeFill

                Behavior on width {
                    NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: card.detail
            dim: true
            elide: Text.ElideRight
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    Layout.fillWidth: true
    spacing: Theme.menuSpacing

    StatCard {
        icon: "cpu"
        title: "CPU"
        value: root.active ? Math.round(SystemStatsService.cpu) + "%" : ""
        detail: !root.active ? "—"
              : SystemStatsService.cpuTemp > 0 ? SystemStatsService.cpuTemp + " °C"
              : SystemStatsService.cpuThreads > 0 ? SystemStatsService.cpuThreads + " threads" : "—"
        fraction: root.active ? SystemStatsService.cpu / 100 : 0
    }

    StatCard {
        icon: "ram"
        title: "RAM"
        value: root.active ? Math.round(SystemStatsService.ram) + "%" : ""
        detail: root.active
              ? SystemStatsService.ramUsedGiB.toFixed(1) + " / " + SystemStatsService.ramTotalGiB.toFixed(1) + " GiB" : "—"
        fraction: root.active ? SystemStatsService.ram / 100 : 0
    }

    StatCard {
        icon: "gpu"
        title: "GPU"
        value: !root.active ? ""
             : !SystemStatsService.gpuAvailable ? "N/A"
             : SystemStatsService.gpuSleeping ? "off"
             : Math.round(SystemStatsService.gpu) + "%"
        detail: !root.active ? "—"
              : !SystemStatsService.gpuAvailable ? "No GPU"
              : SystemStatsService.gpuSleeping ? "Sleeping"
              : SystemStatsService.gpuTemp > 0 ? SystemStatsService.gpuTemp + " °C"
              : SystemStatsService.gpuMemTotalMiB > 0 ? SystemStatsService.gpuMemUsedMiB + " MiB" : "—"
        fraction: root.active && SystemStatsService.gpuAvailable && !SystemStatsService.gpuSleeping
                ? SystemStatsService.gpu / 100 : 0
    }
}
