import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "start"

// Start Menu / Control Center: animated page viewport on top + sliding-pill bottom navigation bar
// (Power on left; Dock > Theme > Display > Notifications > Bluetooth > Sound > Wi-Fi > Main on right).
// Opened by tapping SUPER or clicking the current workspace display on the bar.
DropdownPopup {
    id: root

    readonly property var tabOrder: ["dock", "theme", "display", "notifications", "bluetooth", "sound", "wifi", "home"]

    property string activeTab: "home"
    property int _slideDir: 0
    property bool _morphReady: false
    property bool _holding: false
    property bool _netHolding: false
    property bool _btHolding: false
    property bool _audioHolding: false
    property bool _statsHolding: false

    function switchTab(tabId) {
        if (tabId === root.activeTab) return;
        const fromIdx = root.tabOrder.indexOf(root.activeTab);
        const toIdx = root.tabOrder.indexOf(tabId);
        root._slideDir = (fromIdx >= 0 && toIdx >= 0) ? (toIdx > fromIdx ? 1 : -1) : 0;
        root.activeTab = tabId;
    }

    function cycleTab(delta) {
        const n = root.tabOrder.length;
        const cur = root.tabOrder.indexOf(root.activeTab);
        root._slideDir = delta >= 0 ? 1 : -1;
        root.activeTab = root.tabOrder[cur >= 0 ? (cur + delta + n) % n : 0];
    }

    function _playPageEnter() {
        pageEnterAnim.stop();
        if (!Theme.animEnabled) {
            pageLoader.slideX = 0; pageLoader.slideY = 0; pageLoader.opacity = 1; pageLoader.scale = 1;
            return;
        }
        const dist = Math.round(24 * Theme.fontScale);
        pageLoader.slideX = root._slideDir !== 0 ? root._slideDir * dist : 0;
        pageLoader.slideY = root._slideDir === 0 ? Math.round(10 * Theme.fontScale) : 0;
        pageLoader.opacity = 0; pageLoader.scale = 0.985;
        pageEnterAnim.restart();
    }

    function _componentFor(tabId) {
        const map = { wifi: netComp, sound: audioComp, bluetooth: btComp, notifications: notifComp,
                      display: displayComp, theme: themeComp, dock: dockComp };
        return map[tabId] ?? homeComp;
    }

    function _syncTabHolds(open) {
        const netOn = open && root.activeTab === "wifi";
        if (netOn !== root._netHolding) {
            root._netHolding = netOn;
            NetworkService.setMenuOpen(netOn);
            if (netOn && NetworkService.wifiEnabled && !NetworkService.scanning) NetworkService.scan();
        }
        const btOn = open && root.activeTab === "bluetooth";
        if (btOn !== root._btHolding) { root._btHolding = btOn; BluetoothService.setMenuOpen(btOn); }
        const audioOn = open && (root.activeTab === "home" || root.activeTab === "sound");
        if (audioOn !== root._audioHolding) { root._audioHolding = audioOn; AudioService.setMenuOpen(audioOn); }
        const statsOn = open && root.activeTab === "home";
        if (statsOn !== root._statsHolding) {
            root._statsHolding = statsOn;
            if (statsOn) SystemStatsService.acquire("all"); else SystemStatsService.release("all");
        }
        if (open && root.activeTab === "home") {
            BrightnessService.refresh();
            KeyboardBacklightService.refresh();
        }
        if (open && root.activeTab === "theme") ThemePresets.reload();
        if (open && root.activeTab !== "home") root.focusPanel();
    }

    function _hold(on) {
        if (on === root._holding) return;
        root._holding = on;
        if (on) {
            root._slideDir = 0; root._morphReady = false; root.activeTab = "home";
            SystemInfoService.refresh();
            root._syncTabHolds(true);
        } else {
            root._syncTabHolds(false);
            AppService.releaseCache();
        }
    }

    panelWidth: Math.round(580 * Theme.fontScale)
    centerX: true
    dropFromTop: true
    handlesTab: true
    showFooter: root.activeTab === "home"

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    onVisibleChanged: {
        if (!visible) root._morphReady = false;
        else if (root.isOpen && root.activeTab === "home")
            Qt.callLater(() => { if (root && startSearch) startSearch.focusInput(); });
    }
    onActiveTabChanged: root._syncTabHolds(root.isOpen)
    onTabRequested: backwards => root.cycleTab(backwards ? -1 : 1)
    Component.onDestruction: { root._syncTabHolds(false); root._hold(false); }

    ParallelAnimation {
        id: pageEnterAnim
        NumberAnimation { target: pageLoader; property: "slideX"; to: 0; duration: Theme.durNormal; easing.type: Theme.easing }
        NumberAnimation { target: pageLoader; property: "slideY"; to: 0; duration: Theme.durNormal; easing.type: Theme.easing }
        NumberAnimation { target: pageLoader; property: "opacity"; to: 1; duration: Theme.durNormal; easing.type: Theme.easing }
        NumberAnimation { target: pageLoader; property: "scale"; to: 1; duration: Theme.durNormal; easing.type: Theme.easing }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        Item {
            id: pageViewport
            readonly property real targetH: pageLoader.item ? pageLoader.item.implicitHeight : 0
            Layout.fillWidth: true; Layout.preferredHeight: implicitHeight; implicitHeight: targetH; clip: true

            Behavior on implicitHeight {
                enabled: root._morphReady && Theme.animEnabled
                NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
            }

            Loader {
                id: pageLoader
                property real slideX: 0
                property real slideY: 0
                width: pageViewport.width
                active: root.isOpen || root.visible
                sourceComponent: root._componentFor(root.activeTab)
                transform: Translate { x: pageLoader.slideX; y: pageLoader.slideY }
                onLoaded: {
                    root._playPageEnter();
                    if (!root._morphReady)
                        Qt.callLater(() => { if (root && root.isOpen) root._morphReady = true; });
                }
            }
        }

        StartNavBar {
            activeTab: root.activeTab
            onTabSelected: tabId => root.switchTab(tabId)
            onPowerRequested: PopupService.open(PopupService.makeId("powerOverlay", root.screenName))
        }
    }

    footer: StartSearchBar {
        id: startSearch
        active: root.isOpen && root.activeTab === "home"
        onLaunchDone: root.close()
    }

    Component {
        id: homeComp
        StartHomePage {
            active: root.isOpen || root.visible
            screenName: root.screenName
            onOpenTab: tabId => root.switchTab(tabId)
        }
    }
    Component { id: netComp;     StartNetworkPage { active: root.isOpen || root.visible } }
    Component { id: audioComp;   StartAudioPage {} }
    Component { id: btComp;      StartBluetoothPage { active: root.isOpen || root.visible } }
    Component { id: notifComp;   StartNotificationsPage {} }
    Component { id: displayComp; StartDisplayPage { currentScreenName: root.screenName } }
    Component { id: themeComp;   StartThemePage { active: root.isOpen || root.visible } }
    Component { id: dockComp;    StartDockPage { active: root.isOpen || root.visible } }
}
