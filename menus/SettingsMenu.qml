import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "settings"

// Bar settings: tabbed editor for ConfigService options. Every change applies live
// (Theme derives from ConfigService) and persists automatically.
// The owning module sets menuName / screenName / anchorItem / barWindow.
DropdownPopup {
    id: root

    readonly property var tabNames: ["Size", "Theme", "Effects", "Icons", "Features", "Notify", "System"]
    readonly property var tabPages: [dimensionsTab, themeTab, effectsTab, iconsTab, featuresTab, notifyTab, systemTab]
    // Stored on PopupService so the active tab survives lazy menu unload/reload.
    readonly property int currentTab: Math.max(0, Math.min(PopupService.settingsTab, tabPages.length - 1))
    property bool confirmReset: false

    // Tallest the tab body may get before it scrolls; the rest is banner, tabs, reset
    // card and padding. Matters at large font scales on small screens.
    readonly property real maxBodyHeight: Math.max(Math.round(200 * Theme.fontScale),
        (root.barWindow?.screen?.height ?? 1080) - Theme.barOuterHeight - DockService.reservedBottom
        - Math.round(245 * Theme.fontScale))

    panelWidth: Math.round(440 * Theme.fontScale)
    panelBorderWidth: Theme.thinBorderWidth

    onIsOpenChanged: {
        if (!isOpen) {
            confirmReset = false;
            resetTimer.stop();
        }
    }

    // ── 1. Top Settings Banner (Badge fill) ─────────────────────
    MenuBanner {
        icon: "settings"
        title: "Bar Settings"
        subtitle: "Theme · " + ConfigService.options.themePreset
    }

    // ── 2. Section Tabs Card ────────────────────────────────────
    MenuCard {
        pad: Math.round(Theme.menuPadding * 0.45)

        TabStrip {
            model: root.tabNames
            currentIndex: root.currentTab
            onSelected: index => {
                PopupService.settingsTab = index;
                body.contentY = 0;
            }
        }
    }

    // ── 3. Active Tab (loaded only while the menu is shown) ─────
    Flickable {
        id: body

        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(page.implicitHeight, root.maxBodyHeight)
        contentWidth: width
        contentHeight: page.implicitHeight
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds
        onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, Math.max(0, contentHeight - height)))

        Loader {
            id: page
            width: body.width
            // `visible` keeps it alive during the close animation, then it unloads.
            active: root.isOpen || root.visible
            sourceComponent: root.tabPages[root.currentTab] ?? null
        }
    }

    // ── 4. Reset Card (two clicks within 3 s) ───────────────────
    MenuCard {
        pad: Math.round(Theme.menuPadding * 0.5)

        MenuButton {
            icon: "refresh"
            danger: true
            highlighted: root.confirmReset
            horizontalAlignment: Qt.AlignHCenter
            text: root.confirmReset ? "Click again to reset" : "Reset to Defaults"
            onClicked: {
                if (root.confirmReset) {
                    root.confirmReset = false;
                    resetTimer.stop();
                    ConfigService.resetDefaults();
                } else {
                    root.confirmReset = true;
                    resetTimer.restart();
                }
            }
        }
    }

    Timer {
        id: resetTimer
        interval: 3000
        onTriggered: root.confirmReset = false
    }

    Component {
        id: dimensionsTab
        DimensionsTab {}
    }
    Component {
        id: themeTab
        ThemeTab {}
    }
    Component {
        id: effectsTab
        EffectsTab {}
    }
    Component {
        id: iconsTab
        IconsTab {}
    }
    Component {
        id: featuresTab
        FeaturesTab {}
    }
    Component {
        id: notifyTab
        NotificationsTab {}
    }
    Component {
        id: systemTab
        SystemTab {}
    }
}
