import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Start Menu Dock tab (next to Theme): configure dock visibility (Off / Start Menu / Always),
// tile size, reorder/unpin pinned apps, and search installed programs to add or remove.
Flickable {
    id: root

    property bool active: true
    property string query: ""
    property int selected: 0

    readonly property var modeIds: ["off", "start", "always"]
    readonly property var modeLabels: ["Off", "Start Menu", "Always"]
    readonly property string modeBadge: DockService.mode === "off" ? "Off"
                                      : DockService.mode === "always" ? "Always" : "With Start"
    readonly property var searchResults: root.active ? AppService.search(root.query, 60) : []
    readonly property int rowH: Math.round(38 * Theme.fontScale)

    function move(delta) {
        const n = root.searchResults.length;
        if (n <= 0) return;
        root.selected = (root.selected + delta + n) % n;
        appList.positionViewAtIndex(root.selected, ListView.Contain);
    }

    implicitHeight: Math.min(col.implicitHeight, Math.round(455 * Theme.fontScale))
    contentWidth: width
    contentHeight: col.implicitHeight
    interactive: contentHeight > height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onQueryChanged: root.selected = 0
    onSearchResultsChanged: if (root.selected >= root.searchResults.length) root.selected = Math.max(0, root.searchResults.length - 1)
    onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, Math.max(0, contentHeight - height)))

    ColumnLayout {
        id: col
        width: root.width
        spacing: Theme.menuSpacing

        SectionBar { title: "App Dock"; badge: root.modeBadge }

        MenuCard {
            RowLayout {
                Layout.fillWidth: true
                StyledText { text: "Show dock"; Layout.fillWidth: true }
                StyledText { dim: true; font.pixelSize: Theme.menuFontSizeSmall; text: root.modeBadge }
            }

            TabStrip {
                model: root.modeLabels
                currentIndex: Math.max(0, root.modeIds.indexOf(DockService.mode))
                onSelected: idx => DockService.setMode(root.modeIds[idx])
            }

            SliderRow {
                label: "Icon size"
                from: 36; to: 64; stepSize: 2
                formatter: v => Math.round(v) + " px"
                value: DockService.iconSize
                onMoved: v => DockService.setIconSize(v)
            }
        }

        DockPinnedStrip {}

        MenuCard {
            SearchField {
                placeholder: "Search programs to add or remove…"
                onTextChanged: root.query = text
                onMoveUp: root.move(-1)
                onMoveDown: root.move(1)
                onAccepted: {
                    const entry = root.searchResults[root.selected];
                    if (entry) DockService.toggleApp(entry);
                }
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(Math.max(root.searchResults.length, 1), 5) * root.rowH
                visible: root.searchResults.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.searchResults

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index
                    readonly property bool pinned: DockService.isPinned(modelData)
                    readonly property string ico: AppService.iconSource(modelData)

                    width: appList.width; height: root.rowH
                    radius: Math.max(6, Theme.badgeRadius - 2)
                    color: rowArea.containsMouse || appRow.index === root.selected ? Theme.surfaceHover : "transparent"

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: Math.round(8 * Theme.fontScale); anchors.rightMargin: Math.round(8 * Theme.fontScale)
                        spacing: Math.round(8 * Theme.fontScale)

                        Item {
                            id: rowIconBox
                            implicitWidth: Math.round(22 * Theme.fontScale); implicitHeight: implicitWidth
                            Image {
                                id: rowImg; anchors.fill: parent
                                visible: appRow.ico !== "" && status === Image.Ready
                                source: appRow.ico; sourceSize: Qt.size(rowIconBox.implicitWidth * 2, rowIconBox.implicitHeight * 2)
                                fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false; smooth: true
                            }
                            ThemedIcon { anchors.centerIn: parent; visible: !rowImg.visible; name: "apps"; size: Math.round(16 * Theme.fontScale); color: Theme.textDim }
                        }

                        StyledText { Layout.fillWidth: true; text: appRow.modelData?.name ?? ""; elide: Text.ElideRight }

                        Rectangle {
                            implicitWidth: pinLbl.implicitWidth + Math.round(14 * Theme.fontScale)
                            implicitHeight: Math.round(22 * Theme.fontScale)
                            radius: Math.max(6, Theme.badgeRadius - 3)
                            color: appRow.pinned ? Theme.badgeFill : Theme.surface
                            StyledText {
                                id: pinLbl; anchors.centerIn: parent
                                text: appRow.pinned ? "Pinned" : "+ Add"
                                font.pixelSize: Theme.menuFontSizeSmall
                                font.weight: appRow.pinned ? Font.Bold : Theme.fontWeight
                                color: appRow.pinned ? Theme.badgeFg : Theme.textDim
                            }
                        }
                    }

                    MouseArea {
                        id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onPositionChanged: root.selected = appRow.index
                        onClicked: DockService.toggleApp(appRow.modelData)
                    }
                }
            }

            StyledText {
                visible: root.searchResults.length === 0
                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; dim: true
                text: AppService.apps.length === 0 ? "No applications found" : "No apps match \"" + root.query + "\""
            }
        }
    }
}
