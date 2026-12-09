import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Clean Noctalia-style weather report card (no background image): current icon + temperature,
// divider, and 5-day forecast strip. Fetches only when configured and menu is open.
MenuCard {
    id: root

    spacing: Math.round(Theme.menuSpacing * 0.9)

    // ── Unconfigured / empty state ──────────────────────────────
    RowLayout {
        visible: !WeatherService.configured
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        ThemedIcon {
            name: "weather-partly"
            size: Math.round(28 * Theme.fontScale)
            color: Theme.badgeFill
        }
        StyledText {
            Layout.fillWidth: true
            text: "Weather off — enable auto-location or set a city in Settings → System"
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    // ── Configured: current conditions ──────────────────────────
    RowLayout {
        visible: WeatherService.configured
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        ThemedIcon {
            name: WeatherService.ready ? WeatherService.icon : "weather-partly"
            size: Math.round(38 * Theme.fontScale)
            color: Theme.badgeFill
            opacity: WeatherService.ready ? 1.0 : 0.55
        }

        StyledText {
            text: WeatherService.ready ? (WeatherService.temp + "°" + WeatherService.unit)
                : WeatherService.loading ? "…" : "--°"
            font.pixelSize: Theme.menuFontSizeHuge
            font.weight: Font.Bold
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: WeatherService.ready ? WeatherService.locationName
                    : WeatherService.loading ? "Loading…" : "Unavailable"
                font.pixelSize: Theme.menuFontSizeSmall
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                visible: text !== ""
                text: WeatherService.error !== "" ? WeatherService.error
                    : WeatherService.ready ? WeatherService.label : ""
                color: WeatherService.error !== "" ? Theme.urgent : Theme.textDim
                font.pixelSize: Theme.menuFontSizeSmall
                elide: Text.ElideRight
            }
        }

        Rectangle {
            implicitWidth: Math.round(26 * Theme.fontScale)
            implicitHeight: implicitWidth
            radius: implicitHeight / 2
            color: refreshArea.containsMouse ? Theme.surfaceHover : "transparent"
            border.width: 1
            border.color: Theme.border

            ThemedIcon {
                anchors.centerIn: parent
                name: "refresh"
                size: Math.round(14 * Theme.fontScale)
                color: refreshArea.containsMouse ? Theme.text : Theme.textDim

                RotationAnimation on rotation {
                    running: WeatherService.loading && Theme.animEnabled
                    from: 0; to: 360
                    duration: Theme.durSlow * 3
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                }
            }

            MouseArea {
                id: refreshArea
                anchors.fill: parent
                enabled: !WeatherService.loading
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: WeatherService.refresh()
            }
        }
    }

    // ── Divider + 5-day forecast ────────────────────────────────
    Rectangle {
        visible: WeatherService.configured && WeatherService.ready && WeatherService.days.length > 0
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.border
    }

    RowLayout {
        visible: WeatherService.configured && WeatherService.ready && WeatherService.days.length > 0
        Layout.fillWidth: true
        spacing: Math.round(4 * Theme.fontScale)

        Repeater {
            model: WeatherService.days

            delegate: ColumnLayout {
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Math.round(5 * Theme.fontScale)

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.label
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
                ThemedIcon {
                    Layout.alignment: Qt.AlignHCenter
                    name: modelData.icon
                    size: Math.round(22 * Theme.fontScale)
                    color: Theme.badgeFill
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.high + "°/" + modelData.low + "°"
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }
    }
}
