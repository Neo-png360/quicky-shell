import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"
import "../../components"

// Master Volume / Microphone slider with a clickable `>` / `v` dropdown arrow next to the title
// that expands per-instance (per-application) audio sliders and mute icon badges.
ColumnLayout {
    id: root

    property string label: "Volume"
    property string fallbackIcon: "speaker"
    property string fallbackMuteIcon: "speaker-mute"
    property real value: 100
    property var streams: []            // [{ id, name, icon, volume, muted }]
    property bool expanded: false

    signal toggleExpanded()
    signal moved(real value)
    signal streamVolumeMoved(string streamId, real volume01)
    signal streamMuteToggled(string streamId)

    Layout.fillWidth: true
    spacing: 5

    // ── Header: clickable "Volume >" / "Microphone >" + master % ─────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Item {
            implicitWidth: titleRow.implicitWidth
            implicitHeight: Math.max(titleRow.implicitHeight, Math.round(22 * Theme.fontScale))

            RowLayout {
                id: titleRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(5 * Theme.fontScale)

                StyledText {
                    text: root.label
                    color: hdrMouse.containsMouse ? Theme.accent : Theme.text
                }

                ThemedIcon {
                    name: "chevron-right"
                    size: Math.round(Theme.menuIconSize * 0.72)
                    color: root.expanded || hdrMouse.containsMouse ? Theme.accent : Theme.textDim
                    rotation: root.expanded ? 90 : 0

                    Behavior on rotation {
                        NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
                    }
                }
            }

            MouseArea {
                id: hdrMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleExpanded()
            }
        }

        Item { Layout.fillWidth: true }

        StyledText {
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
            text: Math.round(masterSlider.shownValue) + "%"
        }
    }

    // ── Master ("General Audio") Slider ──────────────────────────────────
    ThemedSlider {
        id: masterSlider
        from: 0
        to: 100
        stepSize: 1
        value: root.value
        wheelEnabled: true
        onMoved: v => root.moved(v)
    }

    // ── Expandable Per-Instance Sliders ──────────────────────────────────
    ColumnLayout {
        visible: root.expanded
        Layout.fillWidth: true
        Layout.topMargin: Math.round(4 * Theme.fontScale)
        spacing: Math.round(8 * Theme.fontScale)

        StyledText {
            visible: (root.streams ?? []).length === 0
            Layout.fillWidth: true
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
            text: "No active apps"
        }

        Repeater {
            model: root.expanded ? (root.streams ?? []) : []

            delegate: ColumnLayout {
                id: row

                required property var modelData
                readonly property string iconUrl: {
                    const raw = String(modelData?.icon ?? "");
                    if (raw === "")
                        return "";
                    return Quickshell.iconPath(raw, true) || Quickshell.iconPath(raw.toLowerCase(), true) || "";
                }

                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.fontScale)

                    Item { Layout.preferredWidth: Math.round(28 * Theme.fontScale) }

                    StyledText {
                        Layout.fillWidth: true
                        text: row.modelData.name ?? ""
                        dim: true
                        font.pixelSize: Theme.menuFontSizeSmall
                        elide: Text.ElideRight
                    }

                    StyledText {
                        dim: true
                        font.pixelSize: Theme.menuFontSizeSmall
                        text: row.modelData.muted ? "MUTE" : Math.round(instSlider.shownValue) + "%"
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.fontScale)

                    Rectangle {
                        Layout.preferredWidth: Math.round(28 * Theme.fontScale)
                        Layout.preferredHeight: Math.round(28 * Theme.fontScale)
                        radius: width / 2
                        color: row.modelData.muted ? Theme.badgeFill
                             : (muteMouse.containsMouse ? Theme.surfaceHover : Theme.surface)
                        border.width: Theme.thinBorderWidth
                        border.color: Theme.border

                        Image {
                            id: appImg
                            anchors.centerIn: parent
                            width: Math.round(17 * Theme.fontScale)
                            height: width
                            visible: !row.modelData.muted && status === Image.Ready
                            source: row.iconUrl
                            sourceSize: Qt.size(36, 36)
                            asynchronous: true
                            smooth: true
                        }

                        ThemedIcon {
                            anchors.centerIn: parent
                            visible: row.modelData.muted || appImg.status !== Image.Ready
                            name: row.modelData.muted ? root.fallbackMuteIcon : root.fallbackIcon
                            size: Math.round(15 * Theme.fontScale)
                            color: row.modelData.muted ? Theme.textOnBadge : Theme.text
                        }

                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.streamMuteToggled(row.modelData.id)
                        }
                    }

                    ThemedSlider {
                        id: instSlider
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        stepSize: 1
                        wheelEnabled: true
                        opacity: row.modelData.muted ? 0.55 : 1.0
                        value: (row.modelData.volume ?? 1) * 100
                        onMoved: v => root.streamVolumeMoved(row.modelData.id, v / 100)
                    }
                }
            }
        }
    }
}
