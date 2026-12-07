import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Notification popups: on/off, position, size, shape, timing, plus a test button.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options
    readonly property var positions: ["top-left", "top-center", "top-right", "bottom-left", "bottom-right"]
    readonly property var positionLabels: ["Top L", "Top", "Top R", "Bot L", "Bot R"]

    spacing: Theme.menuSpacing

    SectionHeader {
        text: "Notifications"
    }

    SwitchRow {
        label: "Show notifications"
        description: "Only one notification daemon can run: turn this off to keep mako / dunst / "
                     + "noctalia's popups instead."
        checked: tab.o.notificationsEnabled
        onToggled: c => ConfigService.set("notificationsEnabled", c)
    }

    ColumnLayout {
        visible: tab.o.notificationsEnabled
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        StyledText {
            text: "Position"
            Layout.fillWidth: true
        }

        TabStrip {
            model: tab.positionLabels
            currentIndex: Math.max(0, tab.positions.indexOf(tab.o.notifPosition))
            onSelected: index => ConfigService.set("notifPosition", tab.positions[index])
        }

        SliderRow {
            label: "Width"
            from: 260
            to: 600
            stepSize: 10
            suffix: " px"
            value: tab.o.notifWidth
            onMoved: v => ConfigService.set("notifWidth", Math.round(v))
        }

        SliderRow {
            label: "Corner radius"
            from: 0
            to: 30
            stepSize: 1
            suffix: " px"
            value: tab.o.notifRadius
            onMoved: v => ConfigService.set("notifRadius", Math.round(v))
        }

        SliderRow {
            label: "Popup time"
            from: 2000
            to: 20000
            stepSize: 1000
            formatter: v => Math.round(v / 1000) + " s  (urgent ones stay)"
            value: tab.o.notificationTimeout
            onMoved: v => ConfigService.set("notificationTimeout", Math.round(v))
        }

        SliderRow {
            label: "Shown at once"
            from: 1
            to: 10
            stepSize: 1
            value: tab.o.notifMaxVisible
            onMoved: v => ConfigService.set("notifMaxVisible", Math.round(v))
        }

        SwitchRow {
            label: "Show app icons"
            checked: tab.o.notifShowIcons
            onToggled: c => ConfigService.set("notifShowIcons", c)
        }

        MenuButton {
            Layout.fillWidth: true
            icon: "refresh"
            text: "Send a test notification"
            horizontalAlignment: Qt.AlignHCenter
            onClicked: NotificationService.sendTest()
        }

        StyledText {
            visible: tab.o.notificationsEnabled && NotificationService.enabled
            Layout.fillWidth: true
            text: "If the test shows another app's popup, that daemon still owns notifications "
                  + "(e.g. run `pkill noctalia`); the bar takes over as soon as it quits."
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }
}
