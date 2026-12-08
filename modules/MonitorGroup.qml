import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "../menus"

// Dedicated monitoring island hosting CPU / RAM / GPU badges (ConfigService.options.monitorItems).
// All badges share ONE lazy SystemStatsMenu anchored to the center of this island (fixed position).
IslandContainer {
    id: root

    readonly property var items: ConfigService.options.monitorItems ?? []
    property string _clickedKind: ""
    shown: root.items.length > 0

    function toggleStats(kind) {
        root._clickedKind = kind;
        statsMenu.toggle();
    }

    Repeater {
        model: root.items

        delegate: Loader {
            id: loader
            required property var modelData

            Layout.preferredWidth: loader.item ? loader.item.implicitWidth : 0
            Layout.preferredHeight: loader.item ? loader.item.implicitHeight : 0
            Layout.alignment: Qt.AlignVCenter
            visible: loader.status === Loader.Ready && loader.item.shown !== false
            asynchronous: false
            source: ModuleRegistry.monitorBadgeUrl(String(loader.modelData))

            onLoaded: {
                loader.item.screenName = Qt.binding(() => root.screenName);
                loader.item.barWindow = Qt.binding(() => root.barWindow);
                loader.item.menuOpen = Qt.binding(() => statsMenu.isOpen
                    && (root._clickedKind === "" || root._clickedKind === loader.item.kind));
                loader.item.toggleMenu.connect(() => root.toggleStats(loader.item.kind));
            }
            onStatusChanged: {
                if (loader.status === Loader.Error)
                    console.warn("[MonitorGroup] failed to load monitor badge:", loader.modelData);
            }
        }
    }

    LazyMenu {
        id: statsMenu
        menuName: "monitor"
        screenName: root.screenName
        onIsOpenChanged: if (!statsMenu.isOpen) root._clickedKind = ""
        popup: Component {
            SystemStatsMenu {
                menuName: statsMenu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
                topOffset: Theme.menuGap
            }
        }
    }
}
