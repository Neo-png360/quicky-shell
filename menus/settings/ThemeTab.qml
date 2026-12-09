import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Color presets (2-column grid with swatch strips), per-key color editor, and MangoWM sync.
ColumnLayout {
    id: tab

    property string openKey: ""          // configKey of the ColorRow whose picker is open

    readonly property var colorRows: [
        { key: "colorIslandBg", label: "Island background" },
        { key: "colorCardBg", label: "Card background" },
        { key: "colorBadgeFill", label: "Badge fill" },
        { key: "colorForeground", label: "Badge text / icons" },
        { key: "colorAccent", label: "Active highlight" },
        { key: "colorBorder", label: "Border" },
        { key: "colorText", label: "Menu text" },
        { key: "colorUrgent", label: "Urgent" },
        { key: "colorCapsule", label: "Play capsule" }
    ]

    // True only while current colors differ from every saved theme in themes/*.json.
    readonly property bool colorsModified: {
        void ThemePresets.version;
        const o = ConfigService.options;
        const cur = {};
        for (const key of ConfigService.colorKeys)
            cur[key] = String(o[key] ?? "").toUpperCase();
        return ThemePresets.findMatchingPreset(cur) === "";
    }

    Component.onCompleted: ThemePresets.reload()

    spacing: Theme.menuSpacing

    MenuCard {
        SectionHeader {
            text: "Presets"
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Math.round(6 * Theme.fontScale)
            rowSpacing: Math.round(6 * Theme.fontScale)

            Repeater {
                model: ThemePresets.names

                delegate: MenuButton {
                    id: presetBtn

                    required property string modelData
                    readonly property var preset: ThemePresets.presets[modelData] ?? ({})
                    readonly property int dot: Math.round(9 * Theme.fontScale)

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1             // equal column widths
                    text: modelData
                    highlighted: ConfigService.options.themePreset === modelData
                    onClicked: ConfigService.applyPreset(modelData)

                    // Swatch strip on a plate of the button color, so a long name never runs under it.
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(Theme.menuPadding * 0.5)
                        anchors.verticalCenter: parent.verticalCenter
                        width: strip.width + 8
                        height: strip.height + 4
                        radius: Math.max(2, Math.round(Theme.badgeRadius / 2))
                        color: presetBtn.color

                        Row {
                            id: strip
                            anchors.centerIn: parent
                            spacing: 2

                            Repeater {
                                model: [presetBtn.preset.colorIslandBg, presetBtn.preset.colorBadgeFill,
                                        presetBtn.preset.colorAccent]

                                delegate: Rectangle {
                                    required property var modelData
                                    width: presetBtn.dot
                                    height: presetBtn.dot
                                    radius: Math.max(2, Math.round(presetBtn.dot / 3))
                                    color: modelData ?? Theme.surface
                                    border.width: 1
                                    border.color: Theme.textFaint
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    MenuCard {
        SectionHeader {
            text: "Colors"
        }

        Repeater {
            model: tab.colorRows

            delegate: ColorRow {
                required property var modelData

                configKey: modelData.key
                label: modelData.label
                expanded: tab.openKey === modelData.key
                onToggleRequested: tab.openKey = expanded ? "" : modelData.key
            }
        }

        StyledText {
            dim: true
            text: "Click a swatch for the picker. Editing any color switches the preset to Custom."
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }

        ThemeSaveBox {
            active: tab.colorsModified
        }

        SectionHeader {
            text: "MangoWM"
            Layout.topMargin: Math.round(Theme.menuSpacing / 2)
        }

        SwitchRow {
            label: "Sync window borders"
            description: "Match MangoWM focus, border & urgent colors to this theme"
            checked: ConfigService.options.syncMangoBorders
            onToggled: c => ConfigService.set("syncMangoBorders", c)
        }

        SwitchRow {
            label: "Matching theme cursor"
            description: "Windows 11 styled cursor colored for each theme (MangoWM, GTK & greeter)"
            checked: ConfigService.options.syncCursorTheme
            onToggled: c => ConfigService.set("syncCursorTheme", c)
        }

        RowLayout {
            visible: ConfigService.options.syncCursorTheme
            Layout.fillWidth: true
            spacing: Math.round(6 * Theme.fontScale)

            StyledText {
                Layout.fillWidth: true
                text: "Cursor size"
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
            }

            Repeater {
                model: [24, 32, 48]

                delegate: MenuButton {
                    required property int modelData
                    implicitWidth: Math.round(52 * Theme.fontScale)
                    text: modelData + " px"
                    highlighted: ConfigService.options.cursorSize === modelData
                    onClicked: ConfigService.set("cursorSize", modelData)
                }
            }
        }
    }
}
