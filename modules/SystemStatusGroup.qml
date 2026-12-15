import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "status"

// One island hosting the status badges listed in ConfigService.options.statusItems
// (ids resolved by ModuleRegistry.statusBadges), plus the required UsbBadge right next to time
// (always enabled, shown automatically whenever a USB drive is plugged in).
IslandContainer {
    id: root

    readonly property var items: ConfigService.options.statusItems ?? []
    connectedPill: ConfigService.options.connectIslandItems
    shown: {
        if (usbBadge.shown) return true;
        let any = false;
        for (let i = 0; i < badgeRepeater.count; i++) {
            const l = badgeRepeater.itemAt(i);
            if (l && l.status === Loader.Ready && l.item && l.item.shown !== false)
                any = true;
        }
        return any;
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
            source: ModuleRegistry.statusBadgeUrl(String(loader.modelData))

            onLoaded: {
                loader.item.screenName = Qt.binding(() => root.screenName);
                loader.item.barWindow = Qt.binding(() => root.barWindow);
                if ("connected" in loader.item)
                    loader.item.connected = Qt.binding(() => root.connectedPill);
            }
            onStatusChanged: {
                if (loader.status === Loader.Error)
                    console.warn("[SystemStatusGroup] failed to load status badge:", loader.modelData);
            }
        }
    }

    UsbBadge {
        id: usbBadge
        screenName: root.screenName
        barWindow: root.barWindow
        connected: root.connectedPill
        visible: shown
        Layout.alignment: Qt.AlignVCenter
    }
}
