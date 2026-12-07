import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Dedicated monitoring island hosting CPU / RAM / GPU badges (ConfigService.options.monitorItems).
// Sits right before SystemStatusGroup by default; collapses completely when empty.
IslandContainer {
    id: root

    readonly property var items: ConfigService.options.monitorItems ?? []
    shown: root.items.length > 0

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
            }
            onStatusChanged: {
                if (loader.status === Loader.Error)
                    console.warn("[MonitorGroup] failed to load monitor badge:", loader.modelData);
            }
        }
    }
}
