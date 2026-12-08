import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "../menus"

// One bar per screen. The window itself is fully transparent: only islands draw.
// Its height/exclusive zone never changes when menus open (menus are separate popups).
PanelWindow {
    id: bar

    required property var modelData            // ShellScreen from Variants
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool hasClipboardWidget: {
        const o = ConfigService.options;
        const hasStatus = [o.layoutLeft, o.layoutCenter, o.layoutRight]
            .some(a => (a ?? []).indexOf("status") >= 0);
        return hasStatus && (o.statusItems ?? []).indexOf("clipboard") >= 0;
    }

    screen: modelData
    color: "transparent"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barOuterHeight
    exclusiveZone: Theme.barOuterHeight

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    Item {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.edgeMargin

        BarSection {
            id: leftSection
            anchors.left: parent.left
            anchors.top: parent.top
            moduleIds: ConfigService.options.layoutLeft
            screenName: bar.screenName
            barWindow: bar
        }

        BarSection {
            id: centerSection
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            moduleIds: ConfigService.options.layoutCenter
            screenName: bar.screenName
            barWindow: bar
        }

        BarSection {
            id: rightSection
            anchors.right: parent.right
            anchors.top: parent.top
            moduleIds: ConfigService.options.layoutRight
            screenName: bar.screenName
            barWindow: bar
        }
    }

    // Centered floating power overlay (Super+P).
    LazyMenu {
        menuName: "powerOverlay"
        screenName: bar.screenName
        popup: Component {
            PowerOverlay {
                menuName: "powerOverlay"
                screenName: bar.screenName
                barWindow: bar
            }
        }
    }

    // Centered clipboard overlay (Super+V) when the bar clipboard widget is disabled.
    LazyMenu {
        menuName: bar.hasClipboardWidget ? "" : "clipboard"
        screenName: bar.screenName
        popup: Component {
            ClipboardMenu {
                menuName: "clipboard"
                screenName: bar.screenName
                barWindow: bar
                panelWidth: Math.round(460 * Theme.fontScale)
                centered: true
                dim: true
            }
        }
    }
}
