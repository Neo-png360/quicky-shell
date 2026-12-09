import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "start"

// Start Menu / Control Center: page area on top + bottom navigation bar
// (Power on left; Theme > Display > Notifications > Bluetooth > Sound > Wi-Fi > Main on right).
// Opened by tapping SUPER or clicking the current workspace display on the bar.
DropdownPopup {
    id: root

    property string activeTab: "home"
    property bool _holding: false
    property bool _netHolding: false
    property bool _btHolding: false

    function _componentFor(tabId) {
        switch (tabId) {
        case "wifi":          return netComp;
        case "sound":         return audioComp;
        case "bluetooth":     return btComp;
        case "notifications": return notifComp;
        case "display":       return displayComp;
        case "theme":         return themeComp;
        default:              return homeComp;
        }
    }

    function _syncNetHold(on) {
        if (on === root._netHolding)
            return;
        root._netHolding = on;
        NetworkService.setMenuOpen(on);
        if (on && NetworkService.wifiEnabled && !NetworkService.scanning)
            NetworkService.scan();
    }

    function _syncBtHold(on) {
        if (on === root._btHolding)
            return;
        root._btHolding = on;
        if (on)
            BluetoothService.scan();
        else
            BluetoothService.stopScan();
    }

    function _syncTabHolds() {
        root._syncNetHold(root.isOpen && root.activeTab === "wifi");
        root._syncBtHold(root.isOpen && root.activeTab === "bluetooth");
        if (root.isOpen && root.activeTab === "theme")
            ThemePresets.reload();
    }

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        AudioService.setMenuOpen(on);
        if (on) {
            root.activeTab = "home";
            SystemInfoService.refresh();
            SystemStatsService.acquire("all");
        } else {
            SystemStatsService.release("all");
            root._syncNetHold(false);
            root._syncBtHold(false);
        }
    }

    panelWidth: Math.round(580 * Theme.fontScale)
    centerX: true

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    onActiveTabChanged: root._syncTabHolds()
    Component.onDestruction: {
        root._syncNetHold(false);
        root._syncBtHold(false);
        root._hold(false);
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        Loader {
            id: pageLoader
            Layout.fillWidth: true
            active: root.isOpen || root.visible
            sourceComponent: root._componentFor(root.activeTab)
        }

        StartNavBar {
            activeTab: root.activeTab
            onTabSelected: tabId => root.activeTab = tabId
            onPowerRequested: PopupService.open(PopupService.makeId("powerOverlay", root.screenName))
        }
    }

    Component {
        id: homeComp
        StartHomePage {
            active: root.isOpen || root.visible
            onOpenTab: tabId => root.activeTab = tabId
        }
    }
    Component {
        id: netComp
        StartNetworkPage { active: root.isOpen || root.visible }
    }
    Component {
        id: audioComp
        StartAudioPage {}
    }
    Component {
        id: btComp
        StartBluetoothPage { active: root.isOpen || root.visible }
    }
    Component {
        id: notifComp
        StartNotificationsPage {}
    }
    Component {
        id: displayComp
        StartDisplayPage { currentScreenName: root.screenName }
    }
    Component {
        id: themeComp
        StartThemePage { active: root.isOpen || root.visible }
    }
}
