import QtQuick
import "../../services"
import "../../components"

// Required USB auto-mount badge placed permanently next to the clock (cannot be toggled off).
// Hidden until a USB storage device is plugged in. Left click → open mounted USB in file manager;
// right click → safely unmount & eject.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: UsbService.hasUsb

    square: true
    icon: "usb"
    fill: Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            UsbService.openFileManager();
        else if (event.button === Qt.RightButton)
            UsbService.ejectPrimary();
    }
}
