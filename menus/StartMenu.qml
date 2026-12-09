import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "start"

// Start Menu / Control Center: left icon sidebar (Dashboard, Wi-Fi, Sound, Notifications, Power)
// + Cupcake mascot & fastfetch dashboard on open. Opened by tapping SUPER or clicking the
// current workspace display on the bar.
DropdownPopup {
    id: root

    property int activeTab: 0
    property bool _holding: false
    property bool _netHolding: false

    readonly property var pageComponents: [homeComp, netComp, audioComp, notifComp]

    function _syncNetHold(on) {
        if (on === root._netHolding)
            return;
        root._netHolding = on;
        NetworkService.setMenuOpen(on);
        if (on && NetworkService.wifiEnabled && !NetworkService.scanning)
            NetworkService.scan();
    }

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        AudioService.setMenuOpen(on);
        if (on) {
            root.activeTab = 0;
            SystemInfoService.refresh();
            SystemStatsService.acquire("all");
        } else {
            SystemStatsService.release("all");
            root._syncNetHold(false);
        }
    }

    panelWidth: Math.round(600 * Theme.fontScale)
    centerX: true

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    onActiveTabChanged: root._syncNetHold(root.isOpen && root.activeTab === 1)
    Component.onDestruction: {
        root._syncNetHold(false);
        root._hold(false);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        StartSidebar {
            activeTab: root.activeTab
            onTabSelected: index => root.activeTab = index
            onPowerRequested: PopupService.open(PopupService.makeId("powerOverlay", root.screenName))
        }

        Loader {
            id: pageLoader
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            active: root.isOpen || root.visible
            sourceComponent: root.pageComponents[root.activeTab] ?? homeComp
        }
    }

    Component {
        id: homeComp
        StartHomePage {
            active: root.isOpen || root.visible
            onOpenTab: index => root.activeTab = index
        }
    }
    Component {
        id: netComp
        StartNetworkPage {
            active: root.isOpen || root.visible
        }
    }
    Component {
        id: audioComp
        StartAudioPage {}
    }
    Component {
        id: notifComp
        StartNotificationsPage {}
    }
}
