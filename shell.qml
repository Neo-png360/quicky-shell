import QtQuick
import Quickshell
import "bar"

// Quickshell only registers QML types for directories reachable through `import` lines.
// Islands are loaded dynamically by URL (ModuleRegistry), so every UI directory MUST be
// imported here or its types ("IslandContainer is not a type") won't resolve.
// Add any new directory (e.g. modules/foo) to this list.
import "services"
import "services/config"
import "services/audio"
import "services/network"
import "components"
import "modules"
import "modules/status"
import "modules/tags"
import "modules/tray"
import "menus"
import "menus/settings"
import "menus/calendar"
import "menus/launcher"
import "menus/clipboard"
import "menus/volume"
import "menus/tray"
import "menus/spotify"
import "menus/start"
import "menus/notifications"
import "menus/network"
import "osd"
import "notifications"
import "widgets"
import "dock"
import "keyboard"

// Entry point: one floating-island bar per connected monitor.
ShellRoot {
    id: shell

    Component.onCompleted: {
        void ClipboardService.available;
        void MangoThemeService.enabled;
        void CursorService.syncKey;
        void WallpaperService.currentWallpaper;
        void WeatherService.configured;
        void GreeterSyncService.syncKey;
        void UsbService.hasUsb;
        void TouchService.probed;
        void RotationService.enabled;
    }

    Variants {
        model: Quickshell.screens

        delegate: Bar {}
    }

    // Desktop / background widgets (WlrLayer.Bottom; unloaded completely when disabled or empty).
    LazyLoader {
        active: WidgetService.enabled && WidgetService.activeCount > 0
        onActiveChanged: if (!active) PopupService.scheduleGc()

        DesktopWidgetsLayer {}
    }

    // Bottom App Dock (WlrLayer.Top; unloaded completely when off or no apps pinned).
    LazyLoader {
        active: DockService.active
        onActiveChanged: if (!active) PopupService.scheduleGc()

        DockLayer {}
    }

    // Virtual on-screen keyboard (WlrLayer.Overlay, keyboardFocus: None; unloaded while hidden).
    LazyLoader {
        active: KeyboardService.visible
        onActiveChanged: if (!active) PopupService.scheduleGc()

        KeyboardLayer {}
    }

    // Notification popups (loaded only while notifications are visible; frees PanelWindow at rest).
    LazyLoader {
        active: NotificationService.enabled && NotificationService.popups.length > 0
        onActiveChanged: if (!active) PopupService.scheduleGc()

        NotificationPopups {}
    }

    // Keybind hooks (`quicky ipc call bar <function>`), see bar/BarIpc.qml.
    BarIpc {}
}
