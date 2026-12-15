import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "volume"

// Output + input (microphone) volume, inline device pickers, and audio backend selector.
// AudioService volumes are 0..1, shown as 0..100 %.
DropdownPopup {
    id: root

    property bool _holding: false
    property string expandedPicker: ""      // "" | "output" | "input"
    property bool outStreamsOpen: false
    property bool inStreamsOpen: false
    readonly property var backendIds: ["auto", "pipewire", "pulseaudio"]
    readonly property string speakerIcon: AudioService.muted ? "speaker-mute"
        : AudioService.volume < 0.34 ? "speaker-low" : "speaker"

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        AudioService.setMenuOpen(on);
        if (!on)
            root.expandedPicker = "";
    }

    function _togglePicker(which) {
        root.expandedPicker = root.expandedPicker === which ? "" : which;
    }

    panelWidth: Math.round(340 * Theme.fontScale)
    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── 1. Top Audio Banner (Badge fill) ────────────────────────
    MenuBanner {
        icon: root.speakerIcon
        title: "Audio"
        subtitle: !AudioService.live ? "Audio control off"
                : (AudioService.deviceName || AudioService.backendLabel)
        valueText: AudioService.muted ? "MUTE" : Math.round(AudioService.volume * 100) + "%"
    }

    // ── 2. Output Card ──────────────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Output" }

        AudioDeviceHeader {
            icon: root.speakerIcon
            title: "Device"
            device: AudioService.deviceName
            devices: AudioService.outputs
            selectable: AudioService.live && AudioService.backend !== "none"
            expanded: root.expandedPicker === "output"
            onToggleExpanded: root._togglePicker("output")
            onDevicePicked: id => {
                AudioService.setDefaultOutput(id);
                root.expandedPicker = "";
            }
        }

        AudioStreamSection {
            enabled: !AudioService.live || AudioService.backend !== "none"
            label: "Volume"
            fallbackIcon: "speaker"
            fallbackMuteIcon: "speaker-mute"
            value: AudioService.volume * 100
            streams: AudioService.outputStreams
            expanded: root.outStreamsOpen
            onToggleExpanded: root.outStreamsOpen = !root.outStreamsOpen
            onMoved: v => AudioService.setVolume(v / 100)
            onStreamVolumeMoved: (id, v01) => AudioService.setOutputStreamVolume(id, v01)
            onStreamMuteToggled: id => AudioService.toggleOutputStreamMute(id)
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

    // ── 3. Input (Microphone) Card ──────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Input" }

        AudioDeviceHeader {
            icon: AudioService.inputMuted ? "mic-mute" : "mic"
            title: "Device"
            device: AudioService.inputName
            devices: AudioService.inputs
            selectable: AudioService.live && AudioService.backend !== "none"
            expanded: root.expandedPicker === "input"
            onToggleExpanded: root._togglePicker("input")
            onDevicePicked: id => {
                AudioService.setDefaultInput(id);
                root.expandedPicker = "";
            }
        }

        AudioStreamSection {
            enabled: !AudioService.live || (AudioService.backend !== "none" && AudioService.inputAvailable)
            label: "Microphone"
            fallbackIcon: "mic"
            fallbackMuteIcon: "mic-mute"
            value: AudioService.inputVolume * 100
            streams: AudioService.inputStreams
            expanded: root.inStreamsOpen
            onToggleExpanded: root.inStreamsOpen = !root.inStreamsOpen
            onMoved: v => AudioService.setInputVolume(v / 100)
            onStreamVolumeMoved: (id, v01) => AudioService.setInputStreamVolume(id, v01)
            onStreamMuteToggled: id => AudioService.toggleInputStreamMute(id)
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

    // ── 4. Audio Backend Card ───────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Audio backend" }

        TabStrip {
            enabled: AudioService.live
            opacity: enabled ? 1.0 : 0.5
            model: ["Auto", "PipeWire", "PulseAudio"]
            currentIndex: Math.max(0, root.backendIds.indexOf(ConfigService.options.audioBackend))
            onSelected: index => AudioService.setBackend(root.backendIds[index])
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
            text: !AudioService.live ? "Audio control is off — enable it in Settings → System"
                : AudioService.detecting ? "Detecting audio tools…"
                : "Using " + AudioService.backendLabel + " · found: "
                  + (AudioService.availableBackends.length > 0 ? AudioService.availableBackends.join(", ") : "nothing")
        }
    }
}
