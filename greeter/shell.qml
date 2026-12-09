import QtQuick
import Quickshell

// Entry point for Quicky Login Manager (greetd greeter).
// Launches one fullscreen surface per connected output; active monitor holds focus.
ShellRoot {
    id: root

    property var activeScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    Variants {
        model: Quickshell.screens

        delegate: GreeterScreen {
            required property var modelData
            targetScreen: modelData
            isPrimary: modelData === (root.activeScreen ?? modelData)
            onFocusRequested: root.activeScreen = modelData
        }
    }
}
