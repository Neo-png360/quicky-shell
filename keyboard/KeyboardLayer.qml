import QtQuick
import Quickshell

// Hosts one KeyboardWindow per connected monitor (unloaded by shell.qml while hidden).
Scope {
    Variants {
        model: Quickshell.screens

        delegate: KeyboardWindow {
            required property var modelData
            targetScreen: modelData
        }
    }
}
