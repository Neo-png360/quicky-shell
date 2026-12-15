import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Live Time & Date display card placed under Cupcake + Fastfetch on StartHomePage.
// Uses global TimeService localization (English / Romanian).
Rectangle {
    id: root

    property string screenName: ""
    readonly property string _cleanFmt: String(ConfigService.options.clockFormat ?? "").replace(/'[^']*'/g, "")
    readonly property bool use12h: /h|ap|AP/.test(_cleanFmt)
    readonly property bool hasSeconds: _cleanFmt.indexOf("s") >= 0
    readonly property string timeFmt: use12h
        ? (hasSeconds ? "h:mm:ss AP" : "h:mm AP")
        : (hasSeconds ? "HH:mm:ss" : "HH:mm")

    Layout.fillWidth: true
    implicitHeight: row.implicitHeight + Math.round(Theme.menuPadding * 1.9)
    radius: Theme.menuRadius
    color: area.containsMouse ? Theme.surfaceHover : Theme.cardBg
    border.width: Theme.thinBorderWidth
    border.color: area.containsMouse ? Theme.textFaint : Theme.border
    scale: area.pressed ? 0.988 : area.containsMouse ? 1.006 : 1.0

    Behavior on color { ColorAnimation { duration: Theme.durFast } }
    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Math.round(Theme.menuPadding * 1.1)
        anchors.rightMargin: Math.round(Theme.menuPadding * 1.1)
        spacing: Theme.menuSpacing

        Rectangle {
            implicitWidth: Math.round(46 * Theme.fontScale)
            implicitHeight: implicitWidth
            radius: Theme.badgeRadius
            color: Theme.badgeFill

            ThemedIcon {
                anchors.centerIn: parent
                name: "calendar"
                size: Math.round(22 * Theme.fontScale)
                color: Theme.badgeFg
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: TimeService.format("dddd")
                color: Theme.badgeFill
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: TimeService.format("d MMMM yyyy")
                dim: true
                font.pixelSize: Theme.menuFontSizeSmall
                elide: Text.ElideRight
            }
        }

        StyledText {
            text: TimeService.format(root.timeFmt)
            font.pixelSize: Math.round(30 * Theme.fontScale)
            font.weight: Font.Bold
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: ConfigService.statusBadgeShown("clock") && root.screenName !== ""
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: PopupService.open(PopupService.makeId("calendar", root.screenName))
    }
}
