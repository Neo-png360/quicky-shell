import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../services"
import "../components"
import "tray"

// Themed DBusMenu popup for a SystemTrayItem, rendered via QsMenuOpener inside DropdownPopup.
// Supports arbitrary submenu drill-down with a Back header, without requiring QApplication.
DropdownPopup {
    id: root

    property var trayItem: null
    property var stack: []                        // [{ title, handle }] for submenu drill-down

    readonly property var currentHandle: root.stack.length > 0
        ? root.stack[root.stack.length - 1].handle
        : (root.trayItem?.menu ?? null)
    readonly property string currentTitle: root.stack.length > 0
        ? root.stack[root.stack.length - 1].title
        : TrayService.labelFor(root.trayItem)
    readonly property string subtitle: root.stack.length === 0 ? TrayService.subtitleFor(root.trayItem) : ""
    readonly property var entries: opener.children ? (opener.children.values ?? []) : []
    readonly property real maxListHeight: Math.round(Theme.menuWidth * 1.45)

    panelWidth: Math.round(Theme.menuWidth * 0.92)
    align: Qt.AlignHCenter

    function pushSubmenu(menuEntry) {
        if (!menuEntry)
            return;
        const next = root.stack.slice();
        next.push({ title: String(menuEntry.text ?? "Submenu"), handle: menuEntry });
        root.stack = next;
    }

    function popSubmenu() {
        if (root.stack.length === 0)
            return;
        root.stack = root.stack.slice(0, root.stack.length - 1);
    }

    Component.onCompleted: if (root.isOpen) loadGrace.restart()
    onTrayItemChanged: root.stack = []
    onIsOpenChanged: if (root.isOpen) loadGrace.restart()
    onClosed: root.stack = []
    onCurrentHandleChanged: if (root.isOpen) loadGrace.restart()

    QsMenuOpener {
        id: opener
        menu: root.currentHandle
    }

    Timer {
        id: loadGrace
        interval: 250
    }

    // Header: app icon + name at root, or Back button when inside a submenu.
    RowLayout {
        visible: root.stack.length === 0
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        IconImage {
            id: headerIcon
            visible: root.trayItem && String(root.trayItem.icon ?? "") !== "" && status !== Image.Error
            implicitSize: Theme.menuIconSize + 4
            source: root.trayItem ? String(root.trayItem.icon ?? "") : ""
            mipmap: true
            asynchronous: true
            Component.onCompleted: if (headerIcon.backer) headerIcon.backer.cache = false
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            StyledText {
                text: root.currentTitle
                font.weight: Font.Bold
                Layout.fillWidth: true
            }

            StyledText {
                visible: root.subtitle !== ""
                text: root.subtitle
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
                Layout.fillWidth: true
            }
        }
    }

    MenuButton {
        visible: root.stack.length > 0
        icon: "chevron-left"
        text: root.currentTitle
        onClicked: root.popSubmenu()
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.border
    }

    // Menu entries (scrollable when an app provides a long list like Steam/Discord)
    Flickable {
        id: listView
        visible: root.entries.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(itemsCol.implicitHeight, root.maxListHeight)
        contentWidth: width
        contentHeight: itemsCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: itemsCol
            width: listView.width
            spacing: Math.max(3, Math.round(Theme.menuSpacing * 0.55))

            Repeater {
                model: opener.children

                delegate: TrayMenuRow {
                    required property var modelData
                    entry: modelData
                    onActivated: root.close()
                    onOpenSubmenu: menuEntry => root.pushSubmenu(menuEntry)
                }
            }
        }
    }

    StyledText {
        visible: root.entries.length === 0
        dim: true
        text: loadGrace.running ? "Loading menu…" : "No menu actions"
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
        Layout.topMargin: 4
        Layout.bottomMargin: 4
    }
}
