import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"
import "../../components"

// Single-file settings location + one-click portable export/import for sharing across users.
MenuCard {
    id: root

    readonly property string displayPath: {
        const p = ConfigService.configPath;
        const home = Quickshell.env("HOME") || "";
        return (home !== "" && p.startsWith(home + "/")) ? ("~/" + p.slice(home.length + 1)) : p;
    }

    SectionHeader { text: "Config & Sharing" }

    StyledText {
        Layout.fillWidth: true
        dim: true
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
        text: "All settings & custom themes are stored in 1 file: " + root.displayPath
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        MenuButton {
            Layout.fillWidth: true
            icon: "clipboard"
            text: "Copy path"
            horizontalAlignment: Qt.AlignHCenter
            onClicked: ConfigService.copyConfigPath()
        }

        MenuButton {
            Layout.fillWidth: true
            icon: "check"
            text: ConfigService.shareBusy ? "Working…" : "Export file"
            highlighted: true
            enabled: !ConfigService.shareBusy
            horizontalAlignment: Qt.AlignHCenter
            onClicked: ConfigService.exportConfig("", false)
        }
    }

    SettingsTextField {
        id: importField
        label: "Import shared config"
        placeholder: "~/quicky-config.json (Enter to apply)"
        text: ""
        onCommitted: t => {
            const raw = t.trim();
            if (raw === "") return;
            const home = Quickshell.env("HOME") || "";
            const resolved = (raw.startsWith("~/") && home !== "") ? (home + raw.slice(1)) : raw;
            ConfigService.importConfig(resolved, false);
        }
    }

    StyledText {
        visible: ConfigService.shareStatus !== ""
        Layout.fillWidth: true
        color: Theme.accent
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
        text: ConfigService.shareStatus
    }
}
