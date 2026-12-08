pragma Singleton

import QtQuick
import Quickshell

// Built-in color presets. Add a preset = add one entry to `presets` and its name to `names`.
// Every preset must define all keys from ConfigDefaults.colorKeys.
Singleton {
    id: root

    readonly property var names: ["Mockup Green", "Nord Frost", "Stardust"]

    readonly property var presets: ({
        "Mockup Green": {
            colorIslandBg: "#0B0D0C", colorBadgeFill: "#00A859", colorForeground: "#000000",
            colorAccent: "#3DFF9A", colorBorder: "#2A2F2C", colorText: "#E6ECE8",
            colorUrgent: "#FF4D4D", colorCapsule: "#E6ECE8"
        },
        "Nord Frost": {
            colorIslandBg: "#2E3440", colorBadgeFill: "#88C0D0", colorForeground: "#2E3440",
            colorAccent: "#ECEFF4", colorBorder: "#4C566A", colorText: "#ECEFF4",
            colorUrgent: "#BF616A", colorCapsule: "#E5E9F0"
        },
        "Stardust": {
            colorIslandBg: "#142923", colorBadgeFill: "#E8A355", colorForeground: "#18221D",
            colorAccent: "#8EE4C4", colorBorder: "#3B5E52", colorText: "#EDF7F1",
            colorUrgent: "#E9533A", colorCapsule: "#F2F6B6"
        }
    })

    function get(name) {
        return presets[name] ?? null;
    }
}
