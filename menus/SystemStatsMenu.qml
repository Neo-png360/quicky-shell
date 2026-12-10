import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// System monitor: CPU, memory and NVIDIA GPU usage with bars. Opened by the cpu/ram/gpu badges.
DropdownPopup {
    id: root

    property bool holding: false                // acquired SystemStatsService("all") while open

    // One stat: icon, label, value on the right, usage bar, dim detail line.
    component StatRow: ColumnLayout {
        id: row

        property string icon: ""
        property string label: ""
        property string value: ""
        property string detail: ""
        property real fraction: 0

        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon {
                name: row.icon
                color: Theme.text
                size: Theme.menuIconSize
            }
            StyledText {
                text: row.label
                font.weight: Font.Bold
                Layout.fillWidth: true
            }
            StyledText {
                text: row.value
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(4, Math.round(6 * Theme.fontScale))
            radius: height / 2
            color: Theme.surfaceHover

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, row.fraction))
                height: parent.height
                radius: height / 2
                color: row.fraction >= 0.9 ? Theme.urgent : Theme.badgeFill

                Behavior on width {
                    NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
                }
            }
        }

        StyledText {
            visible: row.detail !== ""
            text: row.detail
            dim: true
            elide: Text.ElideRight
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }

    // Every value stays fresh while the panel is open (the GPU only if it is awake).
    function hold(on) {
        if (on === root.holding)
            return;
        root.holding = on;
        if (on)
            SystemStatsService.acquire("all");
        else
            SystemStatsService.release("all");
    }
    Component.onCompleted: if (root.isOpen) root.hold(true)
    onIsOpenChanged: root.hold(root.isOpen)
    Component.onDestruction: root.hold(false)

    SectionHeader {
        Layout.fillWidth: true
        text: "System"
    }

    MenuCard {
        StatRow {
            icon: "cpu"
            label: "CPU"
            value: root.visible ? Math.round(SystemStatsService.cpu) + "%" : ""
            detail: !root.visible ? ""
                  : [SystemStatsService.cpuThreads > 0 ? SystemStatsService.cpuThreads + " threads" : "",
                     SystemStatsService.cpuTemp > 0 ? SystemStatsService.cpuTemp + " °C" : ""]
                    .filter(s => s !== "").join(" · ")
            fraction: root.visible ? SystemStatsService.cpu / 100 : 0
        }

        StatRow {
            icon: "ram"
            label: "Memory"
            value: root.visible ? Math.round(SystemStatsService.ram) + "%" : ""
            detail: root.visible ? SystemStatsService.ramUsedGiB.toFixed(1) + " / " + SystemStatsService.ramTotalGiB.toFixed(1) + " GiB" : ""
            fraction: root.visible ? SystemStatsService.ram / 100 : 0
        }

        StatRow {
            icon: "gpu"
            label: "GPU"
            value: !root.visible ? ""
                 : !SystemStatsService.gpuAvailable ? "N/A"
                 : SystemStatsService.gpuSleeping ? "off"
                 : Math.round(SystemStatsService.gpu) + "%"
            detail: !root.visible ? ""
                  : !SystemStatsService.gpuAvailable ? "nvidia-smi not found (install nvidia-utils)"
                  : SystemStatsService.gpuSleeping ? "NVIDIA GPU is powered down — not polled, saves battery"
                  : [SystemStatsService.gpuName,
                     SystemStatsService.gpuMemUsedMiB + " / " + SystemStatsService.gpuMemTotalMiB + " MiB",
                     SystemStatsService.gpuTemp + " °C"].filter(s => s !== "").join(" · ")
            fraction: root.visible ? SystemStatsService.gpu / 100 : 0
        }
    }
}
