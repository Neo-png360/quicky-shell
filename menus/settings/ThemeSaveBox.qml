import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Expandable "Save theme as" panel shown under Colors only when colors differ from saved themes.
// Vertical order: "Save theme as" toggle -> name input box -> "Save" button.
ColumnLayout {
    id: root

    property bool active: false
    property bool expanded: false

    readonly property string cleanName: nameInput.text.trim().replace(/\s+/g, " ")
    readonly property string slug: ThemePresets.slugFor(cleanName)
    readonly property string existingName: slug !== "" ? ThemePresets.existingNameFor(cleanName) : ""
    readonly property bool canSave: slug !== "" && !ThemePresets.saving

    function commit() {
        if (!root.canSave)
            return;
        ThemePresets.saveTheme(root.cleanName, ConfigService.options);
    }

    visible: root.active
    Layout.fillWidth: true
    spacing: Math.round(Theme.menuSpacing * 0.6)

    onActiveChanged: {
        if (!root.active) {
            root.expanded = false;
            nameInput.text = "";
            ThemePresets.clearError();
        }
    }

    Connections {
        target: ThemePresets
        function onThemeSaved() {
            root.expanded = false;
            nameInput.text = "";
        }
    }

    MenuButton {
        Layout.fillWidth: true
        text: "Save theme as"
        trailingText: root.expanded ? "▾" : "▸"
        highlighted: root.expanded
        onClicked: {
            root.expanded = !root.expanded;
            ThemePresets.clearError();
            if (root.expanded)
                Qt.callLater(() => { if (root && nameInput) nameInput.forceActiveFocus(); });
        }
    }

    Rectangle {
        visible: root.expanded
        Layout.fillWidth: true
        implicitHeight: drawer.implicitHeight + Theme.menuPadding
        radius: Theme.badgeRadius
        color: Theme.surface

        ColumnLayout {
            id: drawer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(Theme.menuPadding / 2)
            spacing: Math.round(Theme.menuSpacing * 0.6)

            // Name box directly under "Save theme as".
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(30 * Theme.fontScale)
                radius: Theme.badgeRadius
                color: Theme.menuBg
                border.width: 1
                border.color: nameInput.activeFocus ? Theme.badgeFill : Theme.textFaint

                Behavior on border.color {
                    ColorAnimation { duration: Theme.durFast }
                }

                TextInput {
                    id: nameInput
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.menuPadding * 0.7)
                    anchors.rightMargin: Math.round(Theme.menuPadding * 0.7)
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    selectByMouse: true
                    maximumLength: 48
                    color: Theme.text
                    selectionColor: Theme.badgeFill
                    selectedTextColor: Theme.badgeFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.menuFontSize
                    font.weight: Theme.fontWeight
                    onTextChanged: if (ThemePresets.lastError !== "") ThemePresets.clearError()
                    onAccepted: root.commit()
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            KeyboardService.registerInput(nameInput);
                            KeyboardService.requestShow("", false);
                        } else {
                            KeyboardService.unregisterInput(nameInput);
                        }
                    }
                    Component.onDestruction: KeyboardService.unregisterInput(nameInput)
                    Keys.onEscapePressed: event => {
                        root.expanded = false;
                        nameInput.text = "";
                        ThemePresets.clearError();
                        event.accepted = true;
                    }
                }
                TapHandler {
                    acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                    onTapped: { nameInput.forceActiveFocus(); KeyboardService.requestShow("", true); }
                }

                StyledText {
                    anchors.fill: nameInput
                    verticalAlignment: Text.AlignVCenter
                    visible: nameInput.text === ""
                    text: "Theme name…"
                    color: Theme.textFaint
                }
            }

            // Save button directly under the name box.
            MenuButton {
                Layout.fillWidth: true
                icon: "check"
                horizontalAlignment: Qt.AlignHCenter
                highlighted: root.canSave
                enabled: root.canSave
                text: ThemePresets.saving ? "Saving…"
                    : root.existingName !== "" ? ("Save (overwrite \"" + root.existingName + "\")")
                    : "Save"
                onClicked: root.commit()
            }

            StyledText {
                visible: ThemePresets.lastError !== "" || root.slug !== ""
                Layout.fillWidth: true
                color: ThemePresets.lastError !== "" ? Theme.urgent : Theme.textDim
                font.pixelSize: Theme.menuFontSizeSmall
                wrapMode: Text.WordWrap
                text: ThemePresets.lastError !== ""
                    ? ThemePresets.lastError
                    : "Saves into your single config.json (shareable)"
            }
        }
    }
}
