pragma Singleton

import QtQuick
import Quickshell

// Built-in color presets. Add a preset = add one entry to `presets` and its name to `names`.
// Every preset must define all keys from ConfigDefaults.colorKeys.
Singleton {
    id: root

    readonly property var names: ["Mockup Green", "Cyber Amber", "Monochrome Dark", "Nord Frost", "Crimson Ops"]

    readonly property var presets: ({
        "Mockup Green": {
            colorIslandBg: "#0B0D0C", colorBadgeFill: "#00A859", colorForeground: "#000000",
            colorAccent: "#3DFF9A", colorBorder: "#2A2F2C", colorText: "#E6ECE8",
            colorUrgent: "#FF4D4D", colorCapsule: "#E6ECE8"
        },
        "Cyber Amber": {
            colorIslandBg: "#110D04", colorBadgeFill: "#FFB000", colorForeground: "#110D04",
            colorAccent: "#FFE27A", colorBorder: "#3A2E10", colorText: "#FFF1CC",
            colorUrgent: "#FF3B6B", colorCapsule: "#FFF4D6"
        },
        "Monochrome Dark": {
            colorIslandBg: "#0E0E0E", colorBadgeFill: "#D4D4D4", colorForeground: "#0E0E0E",
            colorAccent: "#FFFFFF", colorBorder: "#333333", colorText: "#EDEDED",
            colorUrgent: "#FF5555", colorCapsule: "#F2F2F2"
        },
        "Nord Frost": {
            colorIslandBg: "#2E3440", colorBadgeFill: "#88C0D0", colorForeground: "#2E3440",
            colorAccent: "#ECEFF4", colorBorder: "#4C566A", colorText: "#ECEFF4",
            colorUrgent: "#BF616A", colorCapsule: "#E5E9F0"
        },
        "Crimson Ops": {
            colorIslandBg: "#0F0708", colorBadgeFill: "#D7263D", colorForeground: "#FFF1F2",
            colorAccent: "#FF8A9A", colorBorder: "#3B1218", colorText: "#FFE5E8",
            colorUrgent: "#FFB000", colorCapsule: "#FFE5E8"
        }
    })

    function get(name) {
        return presets[name] ?? null;
    }
}
