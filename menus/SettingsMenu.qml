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

    readonly property var tabNames: ["Size", "Theme", "Effects", "Icons", "Features", "Widgets", "Notify", "System"]
    readonly property var tabPages: [dimensionsTab, themeTab, effectsTab, iconsTab, featuresTab, widgetsTab, notifyTab, systemTab]
    // Stored on PopupService so the active tab survives lazy menu unload/reload.
    readonly property int currentTab: PopupService.settingsTab
    property bool confirmReset: false

    // Tallest the tab body may get before it scrolls; the rest is title, tabs, reset
    // button and padding. Matters at large font scales on small screens.
    readonly property real maxBodyHeight: Math.max(Math.round(200 * Theme.fontScale),
        (root.barWindow?.screen?.height ?? 1080) - Theme.barOuterHeight
        - Math.round(190 * Theme.fontScale))

    panelWidth: Math.round(476 * Theme.fontScale)
    panelBorderWidth: Theme.thinBorderWidth

    onIsOpenChanged: {
        if (!isOpen)
            confirmReset = false;
    }

    // ── Title ───────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        ThemedIcon {
            name: "settings"
            color: Theme.text
            size: Theme.menuIconSize
        }
        StyledText {
            text: "Bar Settings"
            font.pixelSize: Theme.menuFontSizeLarge
            font.weight: Font.Bold
            Layout.fillWidth: true
        }
        StyledText {
            dim: true
            text: ConfigService.options.themePreset
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    TabStrip {
        model: root.tabNames
        currentIndex: root.currentTab
        onSelected: index => {
            PopupService.settingsTab = index;
            body.contentY = 0;
        }
    }

    // ── Active tab (loaded only while the menu is shown) ───────
    Flickable {
        id: body

        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(page.implicitHeight, root.maxBodyHeight)
        contentWidth: width
        contentHeight: page.implicitHeight
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds

        Loader {
            id: page
            width: body.width
            // `visible` keeps it alive during the close animation, then it unloads.
            active: root.isOpen || root.visible
            sourceComponent: root.tabPages[root.currentTab] ?? null
        }
    }

    // ── Reset (two clicks within 3 s) ───────────────────────────
    MenuButton {
        icon: "refresh"
        danger: true
        horizontalAlignment: Qt.AlignHCenter
        text: root.confirmReset ? "Click again to reset" : "Reset to Defaults"
        onClicked: {
            if (root.confirmReset) {
                root.confirmReset = false;
                ConfigService.resetDefaults();
            } else {
                root.confirmReset = true;
                resetTimer.restart();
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
        id: widgetsTab
        WidgetsTab {}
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
