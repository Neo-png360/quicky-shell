import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../services"
import "../../components"

// Simple 2-column Theme + Wallpaper picker for StartMenu (matching sketch):
//   Each card shows the theme name header on top and its matching wallpaper image underneath.
//   Clicking a card switches both the shell theme colors and the desktop wallpaper via swaybg.
ColumnLayout {
    id: root

    property bool active: true
    readonly property int cardImgH: Math.round(120 * Theme.fontScale)
    readonly property int cardHdrH: Math.round(30 * Theme.fontScale)
    readonly property int gridMaxH: Math.round(360 * Theme.fontScale)

    Layout.fillWidth: true
    spacing: Theme.menuSpacing

    Flickable {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(grid.implicitHeight, root.gridMaxH)
        contentWidth: width
        contentHeight: grid.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        GridLayout {
            id: grid
            width: parent.width
            columns: 2
            columnSpacing: Theme.menuSpacing
            rowSpacing: Theme.menuSpacing

            Repeater {
                model: {
                    void ThemePresets.version;
                    return ThemePresets.names;
                }

                delegate: ClippingRectangle {
                    id: tile

                    required property string modelData
                    readonly property bool selected: ConfigService.options.themePreset === modelData
                    readonly property var preset: ThemePresets.presets[modelData] ?? ({})
                    readonly property string wallUrl: {
                        void ThemePresets.version;
                        return root.active ? ThemePresets.wallpaperUrl(modelData) : "";
                    }

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: root.cardHdrH + root.cardImgH
                    radius: Math.max(8, Theme.menuRadius)
                    color: Theme.cardBg
                    border.width: selected ? 2 : Math.max(1, Theme.thinBorderWidth)
                    border.color: selected ? Theme.badgeFill
                                : tileArea.containsMouse ? Theme.textDim : Theme.border
                    scale: tileArea.pressed ? 0.98 : 1.0

                    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        // ── Top header: Theme name ──────────────
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: root.cardHdrH
                            color: tile.selected ? Theme.badgeFill
                                 : tileArea.containsMouse ? Theme.surfaceHover : Theme.surface

                            Behavior on color { ColorAnimation { duration: Theme.durFast } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(Theme.menuPadding * 0.75)
                                anchors.rightMargin: Math.round(Theme.menuPadding * 0.65)
                                spacing: 6

                                StyledText {
                                    Layout.fillWidth: true
                                    text: tile.modelData
                                    color: tile.selected ? Theme.badgeFg : Theme.text
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }
                                ThemedIcon {
                                    visible: tile.selected
                                    name: "check"
                                    size: Math.round(Theme.menuIconSize * 0.8)
                                    color: Theme.badgeFg
                                }
                            }
                        }

                        // Divider between theme name and image
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: tile.selected ? Theme.badgeFill : Theme.border
                        }

                        // ── Bottom area: Matching wallpaper image ─
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            // Swatch fallback for custom themes without a wallpaper image
                            RowLayout {
                                anchors.fill: parent
                                visible: wallImg.status !== Image.Ready
                                spacing: 0

                                Repeater {
                                    model: [tile.preset.colorIslandBg, tile.preset.colorCardBg,
                                            tile.preset.colorBadgeFill, tile.preset.colorAccent]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        color: modelData ?? Theme.surface
                                    }
                                }
                            }

                            Image {
                                id: wallImg
                                anchors.fill: parent
                                visible: tile.wallUrl !== "" && status === Image.Ready
                                source: tile.wallUrl
                                sourceSize.width: 560
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                            }
                        }
                    }

                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.applyTheme(tile.modelData)
                    }
                }
            }
        }
    }

    StyledText {
        visible: WallpaperService.lastError !== ""
        Layout.fillWidth: true
        text: WallpaperService.lastError
        color: Theme.urgent
        font.pixelSize: Theme.menuFontSizeSmall
        wrapMode: Text.WordWrap
    }
}
