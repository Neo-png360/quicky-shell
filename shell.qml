import QtQuick
import Quickshell
import "bar"

// Quickshell only registers QML types for directories reachable through `import` lines.
// Islands are loaded dynamically by URL (ModuleRegistry), so every UI directory MUST be
// imported here or its types ("IslandContainer is not a type") won't resolve.
// Add any new directory (e.g. modules/foo) to this list.
import "services"
import "services/audio"
import "services/network"
import "components"
import "modules"
import "modules/status"
import "modules/tags"
import "menus"
import "menus/settings"
import "menus/calendar"
import "menus/launcher"
import "menus/clipboard"
import "osd"
import "notifications"

// Entry point: one floating-island bar per connected monitor.
ShellRoot {
    id: shell

    Variants {
        model: Quickshell.screens

        delegate: Bar {}
    }

    // Notification popups (one window, follows the focused monitor).
    NotificationPopups {}

    // Keybind hooks (`qs ipc call bar <function>`), see bar/BarIpc.qml.
    BarIpc {}
}
