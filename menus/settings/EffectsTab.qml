import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Transparency, borders, blur and animation settings in 2 cards.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options

    spacing: Theme.menuSpacing

    MenuCard {
        SectionHeader {
            text: "Transparency & Blur"
        }

        SliderRow {
            label: "Island opacity"
            from: 0.2
            to: 1.0
            stepSize: 0.01
            formatter: v => Math.round(v * 100) + "%"
            value: tab.o.islandOpacity
            onMoved: v => ConfigService.set("islandOpacity", Math.round(v * 100) / 100)
        }

        SliderRow {
            label: "Window opacity"
            from: 0.2
            to: 1.0
            stepSize: 0.01
            formatter: v => Math.round(v * 100) + "%"
            value: tab.o.windowOpacity
            onMoved: v => ConfigService.set("windowOpacity", Math.round(v * 100) / 100)
        }

        SliderRow {
            label: "Border opacity"
            from: 0
            to: 1
            stepSize: 0.01
            formatter: v => Math.round(v * 100) + "%"
            value: tab.o.borderOpacity
            onMoved: v => ConfigService.set("borderOpacity", Math.round(v * 100) / 100)
        }

        SliderRow {
            label: "Border width"
            from: 0
            to: 3
            stepSize: 1
            suffix: " px"
            value: tab.o.borderWidth
            onMoved: v => ConfigService.set("borderWidth", Math.round(v))
        }

        SwitchRow {
            label: "Compositor blur"
            description: "Frosted glass blur on all windows"
            checked: tab.o.compositorBlur
            onToggled: c => ConfigService.set("compositorBlur", c)
        }
    }

    MenuCard {
        SectionHeader {
            text: "Animations"
        }

        SwitchRow {
            label: "Animations"
            description: "Hover, press, open and close transitions"
            checked: tab.o.animationsEnabled
            onToggled: c => ConfigService.set("animationsEnabled", c)
        }

        SliderRow {
            label: "Speed"
            enabled: tab.o.animationsEnabled
            from: 0
            to: 2
            stepSize: 0.1
            formatter: v => v.toFixed(1) + "×"
            value: tab.o.animationSpeed
            onMoved: v => ConfigService.set("animationSpeed", Math.round(v * 10) / 10)
        }

        StyledText {
            dim: true
            text: "0 = instant · 2 = slow & smooth"
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }
}
