import QtQuick
import QtQuick.Effects
import QtQuick.Window
import "../services"

// SVG icon from the active icon pack, recolored with MultiEffect.
// Pack SVGs are pure white (#FFFFFF), so colorization 1.0 yields exactly `color`.
Item {
    id: root

    property string name: ""            // file name without .svg, e.g. "wifi"
    property string pack: ""            // "" = active pack (Theme.iconPack)
    property color color: Theme.badgeFg
    property real size: Theme.iconSize

    implicitWidth: size
    implicitHeight: size

    Image {
        id: img
        readonly property real _dpr: Math.max(1, Window.window ? Window.window.devicePixelRatio : 1)
        anchors.fill: parent
        source: root.name === "" ? ""
              : Theme.iconUrlFor(root.pack !== "" ? root.pack : Theme.iconPack, root.name)
        sourceSize.width: Math.max(1, Math.ceil(root.size * _dpr))
        sourceSize.height: Math.max(1, Math.ceil(root.size * _dpr))
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: false
        asynchronous: false

        // Release the offscreen FBO while hidden or inside a closed popup window.
        layer.enabled: root.name !== "" && root.visible && (!Window.window || Window.window.visible)
        layer.effect: MultiEffect {
            colorization: 1.0
            colorizationColor: root.color
        }
    }
}
