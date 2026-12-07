import QtQuick
import "../services"

// A horizontal group of islands. `moduleIds` come from config.json (layoutLeft/Center/Right)
// and are resolved to files by ModuleRegistry, so adding an island never touches this file.
Row {
    id: section

    property var moduleIds: []
    property string screenName: ""
    property var barWindow: null

    spacing: Theme.islandSpacing
    height: Theme.barHeight

    Repeater {
        model: section.moduleIds

        delegate: Loader {
            id: loader
            required property var modelData

            height: Theme.barHeight
            width: item ? item.implicitWidth : 0
            // Modules hide themselves through the contract property `shown`, never `visible`.
            visible: status === Loader.Ready && item.shown !== false
            asynchronous: false
            source: ModuleRegistry.islandUrl(String(modelData))

            onLoaded: {
                item.screenName = Qt.binding(() => section.screenName);
                item.barWindow = Qt.binding(() => section.barWindow);
            }
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("[BarSection] failed to load island:", modelData);
            }
        }
    }
}
