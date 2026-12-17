import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Backend switches, bar content options, and weather settings in 3 cards.
ColumnLayout {
    id: tab

    readonly property var o: ConfigService.options

    spacing: Theme.menuSpacing

    MenuCard {
        SectionHeader {
            text: "Backends"
        }

        StyledText {
            dim: true
            text: "Off = safe placeholder state, no external commands run."
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }

        SwitchRow {
            label: "Control audio (wpctl / pactl)"
            description: "Backend is auto-detected; change it in the volume menu."
            checked: tab.o.liveAudio
            onToggled: c => ConfigService.set("liveAudio", c)
        }

        SwitchRow {
            label: "Control Wi-Fi (" + NetworkService.backendLabel + ")"
            description: NetworkService.conflictWarning !== ""
                ? NetworkService.conflictWarning
                : "Auto-uses whichever daemon is active (NetworkManager or iwd); Ethernet is always detected via sysfs."
            checked: tab.o.liveNetwork
            onToggled: c => ConfigService.set("liveNetwork", c)
        }

        SwitchRow {
            label: "Switch layouts through MangoWM"
            checked: tab.o.liveLayout
            onToggled: c => ConfigService.set("liveLayout", c)
        }

        SwitchRow {
            label: "Actually run power commands"
            description: "Off = dry run. Commands are editable in config.json: cmdShutdown (\""
                         + tab.o.cmdShutdown + "\"), cmdReboot, cmdSuspend, cmdLogout, cmdLock."
            checked: tab.o.livePower
            onToggled: c => ConfigService.set("livePower", c)
        }
    }

    MenuCard {
        SectionHeader {
            text: "Bar"
        }

        SliderRow {
            label: "Tags shown"
            from: 1
            to: 9
            stepSize: 1
            value: tab.o.tagCount
            onMoved: v => ConfigService.set("tagCount", Math.round(v))
        }

        SwitchRow {
            label: "Hide Spotify island when closed"
            checked: tab.o.spotifyHideWhenClosed
            onToggled: c => ConfigService.set("spotifyHideWhenClosed", c)
        }

        SwitchRow {
            label: "Super+Tab scrolls workspaces"
            description: "Cycle through active monitor workspaces with Super+Tab (Shift reverses)."
            checked: tab.o.superTabWorkspaceScroll
            onToggled: c => ConfigService.set("superTabWorkspaceScroll", c)
        }

        SettingsTextField {
            id: clockField
            label: "Clock format"
            placeholder: "e.g. HH:mm - dd/MM/yyyy"
            text: tab.o.clockFormat
            onCommitted: t => {
                if (t.trim() !== "")
                    ConfigService.set("clockFormat", t);
            }
        }

        StyledText {
            dim: true
            // Live preview of the text being typed; ticks with the shared clock & language.
            text: "Preview: " + TimeService.format(clockField.editText)
                  + (clockField.editText !== tab.o.clockFormat ? "  ·  Enter to apply" : "")
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }

        SliderRow {
            label: "Window title max width"
            from: 120
            to: 800
            stepSize: 10
            suffix: " px"
            value: tab.o.windowTitleMaxWidth
            onMoved: v => ConfigService.set("windowTitleMaxWidth", Math.round(v))
        }
    }

    MenuCard {
        SectionHeader {
            text: "Weather and Calendar"
        }

        StyledText {
            text: "Calendar & date language"
        }

        TabStrip {
            model: ["English", "Romanian"]
            currentIndex: tab.o.dateLanguage === "ro" ? 1 : 0
            onSelected: idx => ConfigService.set("dateLanguage", idx === 1 ? "ro" : "en")
        }

        SwitchRow {
            label: "Auto-detect location (IP)"
            description: "Uses IP geolocation only when turned on and no manual location is set."
            checked: tab.o.weatherAutoLocation
            onToggled: c => ConfigService.set("weatherAutoLocation", c)
        }

        SettingsTextField {
            label: "Location"
            placeholder: "e.g. /Europe/Romania/Bucharest or London"
            text: tab.o.weatherLocation
            onCommitted: t => ConfigService.set("weatherLocation", t.trim())
        }

        SwitchRow {
            label: "Use Fahrenheit (°F)"
            checked: String(tab.o.weatherUnit ?? "C").toUpperCase() === "F"
            onToggled: c => ConfigService.set("weatherUnit", c ? "F" : "C")
        }
    }

    ConfigShareCard {}

    TabletSection {}
}
