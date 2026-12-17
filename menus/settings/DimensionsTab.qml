import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Bar geometry, corner radii and typography in 3 cards. Every control is controlled by
// ConfigService.options and writes back through ConfigService.set (live + persisted).
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options

    spacing: Theme.menuSpacing

    MenuCard {
        SectionHeader {
            text: "Scale"
        }

        SliderRow {
            label: "Global scale"
            from: 0.6
            to: 1.8
            stepSize: 0.05
            formatter: v => Math.round(v * 100) + "% (" + v.toFixed(2) + "×)"
            value: tab.o.uiScale
            // Apply on release so the settings window does not resize under the pointer/finger.
            onReleased: v => ConfigService.set("uiScale", Math.round(v * 100) / 100)
        }

        StyledText {
            dim: true
            text: "Scales the bar, menus, icons, dock, OSD, notifications, and widgets together."
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }

    MenuCard {
        SectionHeader {
            text: "Bar"
        }

        SliderRow {
            label: "Bar height"
            from: 30
            to: 42
            stepSize: 1
            suffix: " px"
            value: tab.o.barHeight
            onMoved: v => ConfigService.set("barHeight", Math.round(v))
        }

        SliderRow {
            label: "Edge margin"
            from: 0
            to: 18
            stepSize: 1
            suffix: " px"
            value: tab.o.barMargin
            onMoved: v => ConfigService.set("barMargin", Math.round(v))
        }

        SliderRow {
            label: "Island spacing"
            from: 0
            to: 24
            stepSize: 1
            formatter: v => Math.round(v) + " px · 8–12 recommended"
            value: tab.o.islandSpacing
            onMoved: v => ConfigService.set("islandSpacing", Math.round(v))
        }

        SliderRow {
            label: "Slider thickness"
            from: 6
            to: 24
            stepSize: 1
            suffix: " px"
            value: tab.o.sliderThickness
            onMoved: v => ConfigService.set("sliderThickness", Math.round(v))
        }

        SliderRow {
            label: "Bar items radius"
            from: 0
            to: Theme.badgeRadiusMax
            stepSize: 1
            formatter: v => Math.round(v) === 0 ? "square" : Math.round(v) + " px"
            value: tab.o.barItemRadius
            onMoved: v => ConfigService.set("barItemRadius", Math.round(v))
        }
    }

    MenuCard {
        SectionHeader {
            text: "Corners"
        }

        SliderRow {
            label: "Island corner radius"
            from: 0
            to: 40
            stepSize: 1
            formatter: v => Math.round(v) === 0 ? "square" : Math.round(v) + " px"
            value: tab.o.islandRadius
            onMoved: v => {
                const r = Math.round(v);
                ConfigService.set("islandRadius", r);
                ConfigService.set("badgeRadius", r <= 0 ? 0
                    : Math.max(0, Math.min(Theme.badgeRadiusMax, Math.round(r * Theme.badgeRadiusMax / 20))));
            }
        }

        SliderRow {
            label: "Badge corner radius"
            from: 0
            to: Theme.badgeRadiusMax
            stepSize: 1
            formatter: v => Math.round(v) === 0 ? "square" : Math.round(v) + " px"
            value: tab.o.badgeRadius
            onMoved: v => ConfigService.set("badgeRadius", Math.round(v))
        }

        SliderRow {
            label: "Window item padding"
            from: 4
            to: 28
            stepSize: 1
            suffix: " px"
            value: tab.o.windowPadding
            onMoved: v => ConfigService.set("windowPadding", Math.round(v))
        }

        SliderRow {
            label: "Workspace tag roundness"
            from: 0
            to: 100
            stepSize: 5
            formatter: v => Math.round(v) === 0 ? "square" : Math.round(v) === 100 ? "round" : Math.round(v) + "%"
            value: tab.o.tagRoundness
            onMoved: v => ConfigService.set("tagRoundness", Math.round(v))
        }
    }

    MenuCard {
        SectionHeader {
            text: "Typography"
        }

        SliderRow {
            label: "Font scale"
            from: 0.7
            to: 1.5
            stepSize: 0.05
            formatter: v => v.toFixed(2) + "×"
            value: tab.o.fontScale
            // This menu resizes with the font scale, so apply on release instead of while
            // dragging (the slider would otherwise move under the cursor).
            onReleased: v => ConfigService.set("fontScale", Math.round(v * 100) / 100)
        }

        FontPicker {
            label: "Font family"
            current: tab.o.fontFamily
            onPicked: family => ConfigService.set("fontFamily", family)
        }
    }
}
