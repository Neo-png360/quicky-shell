import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"
import "../volume"

// Sound page inside StartMenu: output & input device pickers, volume sliders, backend picker.
ColumnLayout {
    id: root

    property string expandedPicker: ""
    readonly property var backendIds: ["auto", "pipewire", "pulseaudio"]
    readonly property string speakerIcon: AudioService.muted ? "speaker-mute"
        : AudioService.volume < 0.34 ? "speaker-low" : "speaker"

    function _toggle(which) {
        root.expandedPicker = root.expandedPicker === which ? "" : which;
    }

    spacing: Theme.menuSpacing

    MenuCard {
        AudioDeviceHeader {
            icon: root.speakerIcon
            title: "Output"
            device: AudioService.deviceName
            devices: AudioService.outputs
            selectable: AudioService.live && AudioService.backend !== "none"
            expanded: root.expandedPicker === "output"
            onToggleExpanded: root._toggle("output")
            onDevicePicked: id => { AudioService.setDefaultOutput(id); root.expandedPicker = ""; }
        }

        SliderRow {
            Layout.fillWidth: true
            enabled: !AudioService.live || AudioService.backend !== "none"
            label: "Volume"
            from: 0; to: 100; stepSize: 1
            wheelEnabled: true
            value: AudioService.volume * 100
            formatter: v => Math.round(v) + "%"
            onMoved: v => AudioService.setVolume(v / 100)
        }

        MenuButton {
            Layout.fillWidth: true
            enabled: !AudioService.live || AudioService.backend !== "none"
            icon: AudioService.muted ? "speaker" : "speaker-mute"
            text: AudioService.muted ? "Unmute output" : "Mute output"
            highlighted: AudioService.muted
            onClicked: AudioService.toggleMute()
        }
    }

    MenuCard {
        AudioDeviceHeader {
            icon: AudioService.inputMuted ? "mic-mute" : "mic"
            title: "Input"
            device: AudioService.inputName
            devices: AudioService.inputs
            selectable: AudioService.live && AudioService.backend !== "none"
            expanded: root.expandedPicker === "input"
            onToggleExpanded: root._toggle("input")
            onDevicePicked: id => { AudioService.setDefaultInput(id); root.expandedPicker = ""; }
        }

        SliderRow {
            Layout.fillWidth: true
            enabled: !AudioService.live || (AudioService.backend !== "none" && AudioService.inputAvailable)
            label: "Microphone"
            from: 0; to: 100; stepSize: 1
            wheelEnabled: true
            value: AudioService.inputVolume * 100
            formatter: v => Math.round(v) + "%"
            onMoved: v => AudioService.setInputVolume(v / 100)
        }

        MenuButton {
            Layout.fillWidth: true
            enabled: !AudioService.live || (AudioService.backend !== "none" && AudioService.inputAvailable)
            icon: AudioService.inputMuted ? "mic" : "mic-mute"
            text: AudioService.inputMuted ? "Unmute microphone" : "Mute microphone"
            highlighted: AudioService.inputMuted
            onClicked: AudioService.toggleInputMute()
        }
    }

    MenuCard {
        SectionHeader { text: "Audio backend" }

        TabStrip {
            enabled: AudioService.live
            opacity: enabled ? 1.0 : 0.5
            model: ["Auto", "PipeWire", "PulseAudio"]
            currentIndex: Math.max(0, root.backendIds.indexOf(ConfigService.options.audioBackend))
            onSelected: index => AudioService.setBackend(root.backendIds[index])
        }
    }
}
