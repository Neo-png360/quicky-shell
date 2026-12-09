pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Desktop notification daemon (DBus org.freedesktop.Notifications). Only ONE program can own
// that name: turn "Notifications" off in Settings → Notify to leave it to mako / dunst /
// noctalia. Popups are rendered by notifications/NotificationPopups.qml; recent history is
// shown in the Start Menu's Notification Center.
Singleton {
    id: root

    readonly property bool enabled: ConfigService.options.notificationsEnabled
    property bool dnd: false
    // Active floating popups (newest first, at most `maxPopups`; hidden while DND is on).
    readonly property var popups: {
        if (root.dnd)
            return [];
        const list = Array.from(loader.item?.trackedNotifications?.values ?? []);
        return list.reverse().slice(0, root.maxPopups);
    }
    readonly property int count: loader.item?.trackedNotifications?.values?.length ?? 0
    readonly property int maxPopups: Math.max(1, Math.min(10, ConfigService.options.notifMaxVisible))
    readonly property var history: _history

    property var _history: []
    property int _nextHistoryId: 1

    // Shows a sample popup (needs `notify-send` from libnotify).
    function sendTest() {
        Quickshell.execDetached(["notify-send", "-a", "Floating Islands", "Test notification",
                                 "This is how your notifications look. Hover to keep it open."]);
    }

    function dismiss(n) {
        if (n)
            n.dismiss();
    }
    function expire(n) {
        if (n)
            n.expire();
    }
    function clearAll() {
        for (const n of Array.from(loader.item?.trackedNotifications?.values ?? []))
            n.dismiss();
    }
    function removeHistory(id) {
        root._history = root._history.filter(item => item.id !== id);
    }
    function clearHistory() {
        root.clearAll();
        root._history = [];
    }

    // ms until the popup times out; 0 = stays until dismissed (critical notifications).
    // The app's own timeout (seconds) wins when it gives one.
    function timeoutMs(n) {
        if (!n || n.urgency === NotificationUrgency.Critical)
            return 0;
        const t = Number(n.expireTimeout);
        return t > 0 ? Math.round(t * 1000) : Math.max(1000, ConfigService.options.notificationTimeout);
    }

    function iconSource(n) {
        const img = String(n?.image ?? "");
        if (img !== "")
            return img.startsWith("/") ? "file://" + img : img;
        const icon = String(n?.appIcon ?? "");
        if (icon === "")
            return "";
        if (icon.startsWith("/"))
            return "file://" + icon;
        return icon.startsWith("file:") || icon.startsWith("image:") ? icon : Quickshell.iconPath(icon, true);
    }

    function _recordHistory(n) {
        if (!n)
            return;
        const entry = {
            id: root._nextHistoryId++,
            appName: String(n.appName || "Notification"),
            summary: String(n.summary ?? ""),
            body: String(n.body ?? ""),
            iconSource: root.iconSource(n),
            timeText: Qt.formatDateTime(new Date(), "HH:mm"),
            critical: n.urgency === NotificationUrgency.Critical
        };
        root._history = [entry].concat(root._history).slice(0, 30);
    }

    LazyLoader {
        id: loader
        active: root.enabled

        NotificationServer {
            bodySupported: true
            bodyMarkupSupported: true
            actionsSupported: true
            imageSupported: true
            onNotification: n => {
                root._recordHistory(n);
                if (root.dnd && n.urgency !== NotificationUrgency.Critical) {
                    n.expire();
                    return;
                }
                n.tracked = true;
                const all = Array.from(trackedNotifications?.values ?? []);
                let excess = all.length - 25;
                for (let i = 0; i < all.length && excess > 0; i++) {
                    if (all[i] && all[i] !== n && all[i].urgency !== NotificationUrgency.Critical) {
                        all[i].expire();
                        excess--;
                    }
                }
            }
        }
    }
}
