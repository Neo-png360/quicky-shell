import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "notifications"

// Notification History dropdown opened from the right-most bar island (NotificationButton).
DropdownPopup {
    id: root

    readonly property int count: NotificationService.history.length
    readonly property string subtitleText: NotificationService.dnd
        ? "Do Not Disturb is active"
        : count === 0 ? "All caught up"
        : count + (count === 1 ? " notification in history" : " notifications in history")

    panelWidth: Math.round(380 * Theme.fontScale)

    MenuBanner {
        icon: "bell"
        title: "Notifications"
        subtitle: root.subtitleText
        valueText: count > 0 ? String(count) : ""
    }

    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.8)

        SwitchRow {
            Layout.fillWidth: true
            label: "Do Not Disturb"
            description: "Silence popups while keeping history"
            checked: NotificationService.dnd
            onToggled: c => NotificationService.dnd = c
        }

        MenuButton {
            visible: root.count > 0
            Layout.fillWidth: true
            icon: "close"
            text: "Clear notification history"
            danger: true
            onClicked: NotificationService.clearHistory()
        }
    }

    NotificationHistoryList {
        maxListHeight: Math.round(360 * Theme.fontScale)
    }
}
