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
    connectedPill: ConfigService.options.connectIslandItems
    shown: {
        let any = false;
        for (let i = 0; i < badgeRepeater.count; i++) {
            const l = badgeRepeater.itemAt(i);
            if (l && l.status === Loader.Ready && l.item && l.item.shown !== false)
                any = true;
        }
        return any;
    }

    function toggleStats(kind) {
        root._clickedKind = kind;
        statsMenu.toggle();
    }

    Repeater {
        id: badgeRepeater
        model: root.items

        delegate: Loader {
            id: loader
            required property var modelData

            Layout.preferredWidth: loader.item ? loader.item.implicitWidth : 0
            Layout.preferredHeight: loader.item ? loader.item.implicitHeight : 0
            Layout.alignment: Qt.AlignVCenter
            visible: loader.status === Loader.Ready && loader.item && loader.item.shown !== false
            asynchronous: false
            source: ModuleRegistry.monitorBadgeUrl(String(loader.modelData))

            onLoaded: {
                const it = loader.item;
                if (!it)
                    return;
                it.screenName = Qt.binding(() => root.screenName);
                it.barWindow = Qt.binding(() => root.barWindow);
                if ("connected" in it)
                    it.connected = Qt.binding(() => root.connectedPill);
                it.menuOpen = Qt.binding(() => statsMenu.isOpen
                    && (root._clickedKind === "" || root._clickedKind === (loader.item ? loader.item.kind : "")));
                it.toggleMenu.connect(() => {
                    if (loader.item)
                        root.toggleStats(loader.item.kind);
                });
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
