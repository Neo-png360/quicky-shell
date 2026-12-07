pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Desktop notification daemon (DBus org.freedesktop.Notifications). Only ONE program can own
// that name: turn "Notifications" off in Settings → Features to leave it to mako / dunst /
// noctalia. Popups are rendered by notifications/NotificationPopups.qml.
Singleton {
    id: root

    readonly property bool enabled: ConfigService.options.notificationsEnabled
    // Newest first, at most `maxPopups`.
    readonly property var popups: {
        const list = Array.from(loader.item?.trackedNotifications?.values ?? []);
        return list.reverse().slice(0, root.maxPopups);
    }
    readonly property int count: loader.item?.trackedNotifications?.values?.length ?? 0
    readonly property int maxPopups: Math.max(1, Math.min(10, ConfigService.options.notifMaxVisible))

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

    LazyLoader {
        id: loader
        active: root.enabled

        NotificationServer {
            bodySupported: true
            bodyMarkupSupported: true
            actionsSupported: true
            imageSupported: true
            onNotification: n => {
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
