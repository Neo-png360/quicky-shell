import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// One bar per screen. The window itself is fully transparent: only islands draw.
// Its height/exclusive zone never changes when menus open (menus are separate popups).
PanelWindow {
    id: bar

    required property var modelData            // ShellScreen from Variants
    readonly property string screenName: modelData ? modelData.name : ""

    screen: modelData
    color: "transparent"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight + Theme.edgeMargin
    exclusiveZone: Theme.barHeight + Theme.edgeMargin

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    Item {
        id: content
        anchors.fill: parent
        anchors.topMargin: Theme.edgeMargin
        anchors.leftMargin: Theme.edgeMargin
        anchors.rightMargin: Theme.edgeMargin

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
}
