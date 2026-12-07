import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Transparency, borders, blur and animation settings.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options

    spacing: Theme.menuSpacing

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

    SliderRow {
        label: "Menu shadow"
        from: 0
        to: 100
        stepSize: 5
        enabled: !(tab.o.compositorBlur && tab.o.blurViaMango)
        formatter: v => (tab.o.compositorBlur && tab.o.blurViaMango) ? "off (Mango blur)" : Math.round(v) + "%"
        value: tab.o.menuShadow
        onMoved: v => ConfigService.set("menuShadow", Math.round(v))
    }

    SwitchRow {
        label: "Compositor blur"
        description: "Frosted tint on islands"
        checked: tab.o.compositorBlur
        onToggled: c => ConfigService.set("compositorBlur", c)
    }

    SwitchRow {
        label: "Apply via MangoWM"
        description: "Runs mmsg setoption blur_layer. Global for all layer surfaces; needs blur=1 in mango config."
        enabled: tab.o.compositorBlur
        opacity: enabled ? 1.0 : 0.6
        checked: tab.o.blurViaMango
        onToggled: c => ConfigService.set("blurViaMango", c)
    }

    SectionHeader {
        text: "Animations"
        Layout.topMargin: Math.round(Theme.menuSpacing / 2)
    }

    SwitchRow {
        label: "Animations"
        description: "Hover, press, open and close transitions"
        checked: tab.o.animationsEnabled
        onToggled: c => ConfigService.set("animationsEnabled", c)
    }

    SliderRow {
        label: "Speed"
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
