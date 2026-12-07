import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// One island hosting the status badges listed in ConfigService.options.statusItems
// (ids resolved by ModuleRegistry.statusBadges). Badges hide themselves through `shown`.
IslandContainer {
    id: root

    Repeater {
        model: ConfigService.options.statusItems

        delegate: Loader {
            id: loader
            required property var modelData

            Layout.preferredWidth: loader.item ? loader.item.implicitWidth : 0
            Layout.preferredHeight: loader.item ? loader.item.implicitHeight : 0
            Layout.alignment: Qt.AlignVCenter
            visible: loader.status === Loader.Ready && loader.item.shown !== false
            asynchronous: false
            source: ModuleRegistry.statusBadgeUrl(String(loader.modelData))

            onLoaded: {
                loader.item.screenName = Qt.binding(() => root.screenName);
                loader.item.barWindow = Qt.binding(() => root.barWindow);
            }
            onStatusChanged: {
                if (loader.status === Loader.Error)
                    console.warn("[SystemStatusGroup] failed to load status badge:", loader.modelData);
            }
        }
    }
}
