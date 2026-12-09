import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"
import "../../components"

// Display / Login Screen Monitor selector for StartMenu:
//   Card 1: Big monitor icon + current login screen target + manual monitor-rule sync button
//   Card 2: Auto + connected monitors list (saves greeterMonitor & syncs to /var/lib/quicky-greeter)
ColumnLayout {
    id: root

    property string currentScreenName: ""
    readonly property string selectedMonitor: String(ConfigService.options.greeterMonitor ?? "").trim()
    readonly property bool selectedConnected: {
        if (root.selectedMonitor === "") return true;
        const list = Quickshell.screens;
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === root.selectedMonitor) return true;
        }
        return false;
    }

    function pickMonitor(name) {
        ConfigService.set("greeterMonitor", name);
        ConfigService.saveNow();
        GreeterSyncService.syncNow();
    }

    function screenLabel(s) {
        const name = String(s?.name ?? "Display");
        const model = String(s?.model ?? "").trim();
        const suffix = name === root.currentScreenName ? " (Current)" : "";
        return model !== "" && model !== name ? name + suffix + " · " + model : name + suffix;
    }

    function screenMeta(s) {
        const w = Math.round(Number(s?.width) || 0);
        const h = Math.round(Number(s?.height) || 0);
        const dpr = Number(s?.devicePixelRatio) || 1;
        const base = w > 0 && h > 0 ? (w + "×" + h) : "";
        return dpr !== 1 ? (base !== "" ? base + " @" + dpr.toFixed(1) + "x" : dpr.toFixed(1) + "x") : base;
    }

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Theme.menuSpacing

    // ── Card 1: Big monitor icon + active target & sync action ──
    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuPadding * 1.1)

            Rectangle {
                implicitWidth: Math.round(68 * Theme.fontScale)
                implicitHeight: implicitWidth
                radius: Theme.menuRadius
                color: Theme.surface

                ThemedIcon {
                    anchors.centerIn: parent
                    name: "monitor"
                    size: Math.round(36 * Theme.fontScale)
                    color: root.selectedMonitor !== "" ? Theme.badgeFill : Theme.text
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.menuSpacing * 0.65)

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.menuRowHeight
                    radius: Theme.badgeRadius
                    color: root.selectedMonitor !== "" ? Theme.badgeFill : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.menuPadding * 0.8
                        anchors.rightMargin: Theme.menuPadding * 0.8
                        spacing: Theme.menuSpacing

                        ThemedIcon {
                            name: "monitor"
                            size: Theme.menuIconSize
                            color: root.selectedMonitor !== "" ? Theme.badgeFg : Theme.text
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: root.selectedMonitor !== ""
                                ? "Login monitor · " + root.selectedMonitor
                                : "Login monitor · Auto"
                            color: root.selectedMonitor !== "" ? Theme.badgeFg : Theme.text
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                    }
                }

                MenuButton {
                    Layout.fillWidth: true
                    icon: "refresh"
                    text: "Sync display modes to greeter"
                    trailingText: GreeterSyncService.syncing ? "Syncing…"
                                : GreeterSyncService.syncCount > 0 ? "Synced" : ""
                    onClicked: GreeterSyncService.syncNow()
                }
            }
        }
    }

    // ── Card 2: Monitor selection list ──────────────────────────
    MenuCard {
        Layout.fillHeight: true

        SectionHeader {
            Layout.fillWidth: true
            text: "Login Screen Display"
            showLine: false
        }

        MenuButton {
            Layout.fillWidth: true
            icon: "monitor"
            text: "Auto (first detected)"
            trailingText: root.selectedMonitor === "" ? "Active" : ""
            highlighted: root.selectedMonitor === ""
            onClicked: root.pickMonitor("")
        }

        Repeater {
            model: Quickshell.screens

            delegate: MenuButton {
                required property var modelData
                readonly property bool isPicked: root.selectedMonitor === modelData.name

                Layout.fillWidth: true
                icon: "monitor"
                text: root.screenLabel(modelData)
                trailingText: root.screenMeta(modelData)
                highlighted: isPicked
                onClicked: root.pickMonitor(modelData.name)
            }
        }

        MenuButton {
            visible: root.selectedMonitor !== "" && !root.selectedConnected
            Layout.fillWidth: true
            icon: "monitor"
            text: root.selectedMonitor
            trailingText: "Disconnected"
            highlighted: true
            onClicked: root.pickMonitor("")
        }

        StyledText {
            Layout.fillWidth: true
            text: "Chooses which monitor shows the Quicky greetd login card and syncs MangoWM refresh/resolution rules."
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
            wrapMode: Text.WordWrap
        }
    }
}
