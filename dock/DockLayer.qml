import QtQuick
import Quickshell
import "../services"

// Hosts one DockWindow per connected monitor (unloaded completely by shell.qml when off or empty).
Scope {
    Variants {
        model: Quickshell.screens

        delegate: DockWindow {
            required property var modelData
            targetScreen: modelData
        }
    }
}
