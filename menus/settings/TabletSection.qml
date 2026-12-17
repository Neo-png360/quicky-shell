import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Tablet-laptop, touchscreen, auto-rotate, and on-screen keyboard settings card for SystemTab.
MenuCard {
    id: root

    readonly property var o: ConfigService.options

    SectionHeader {
        text: "Tablet & Touch"
        trailing: CircleIconButton {
            icon: "refresh"
            size: Math.round(24 * Theme.fontScale)
            iconSize: Math.round(13 * Theme.fontScale)
            onClicked: TouchService.refresh()
        }
    }

    StyledText {
        dim: true
        text: "Touchscreen: " + TouchService.statusText
            + (TouchService.isConvertible ? " (2-in-1)" : "")
            + (TouchService.tabletMode ? " · Tablet mode" : "")
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
        Layout.fillWidth: true
    }

    SwitchRow {
        label: "Enable touchscreen"
        description: "Syncs touch_enable and display mapping to ~/.config/mango/cfg/quicky-tablet.conf."
        checked: root.o.touchEnabled
        onToggled: c => TouchService.setTouchEnabled(c)
    }

    SwitchRow {
        label: "Mouse emulation for non-touch apps"
        description: "Emulates left-click/drag when tapping surfaces that do not support wl_touch."
        enabled: root.o.touchEnabled
        checked: root.o.touchMouseEmulation
        onToggled: c => TouchService.setMouseEmulation(c)
    }

    SwitchRow {
        label: "Auto-rotate screen"
        description: RotationService.available
            ? "Uses iio-sensor-proxy accelerometer and wlr-randr on " + RotationService.outputName + "."
            : "Unavailable (" + RotationService.statusText + "; needs iio-sensor-proxy & wlr-randr)."
        enabled: RotationService.available || RotationService.enabled
        checked: root.o.autoRotate
        onToggled: c => RotationService.setEnabled(c)
    }

    SwitchRow {
        label: "Auto-show on-screen keyboard"
        description: KeyboardService.backend === "none"
            ? "Install wtype (or ydotool) so the keyboard can type into Wayland apps."
            : "Opens when tapping a shell text input with touch or while in tablet mode."
        checked: root.o.oskAutoShow
        onToggled: c => ConfigService.set("oskAutoShow", c)
    }
}
