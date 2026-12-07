import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Output + input (microphone) volume, plus the audio backend selector.
// AudioService volumes are 0..1, shown as 0..100 %.
DropdownPopup {
    id: root

    property bool _holding: false
    readonly property var backendIds: ["auto", "pipewire", "pulseaudio"]
    readonly property string speakerIcon: AudioService.muted ? "speaker-mute"
        : AudioService.volume < 0.34 ? "speaker-low" : "speaker"

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        AudioService.setMenuOpen(on);
    }

    panelWidth: Math.round(320 * Theme.fontScale)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // Icon + bold title + dim device name on the right.
    component DeviceHeader: RowLayout {
        id: header

        property string icon: ""
        property string title: ""
        property string device: ""

        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: header.icon
            color: Theme.text
            size: Theme.menuIconSize
        }
        StyledText {
            text: header.title
            font.weight: Font.Bold
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: header.device
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    // ── Output ──────────────────────────────────────────────────
    DeviceHeader {
        icon: root.speakerIcon
        title: "Output"
        device: AudioService.deviceName
    }

    SliderRow {
        Layout.fillWidth: true
        label: "Volume"
        from: 0
        to: 100
        stepSize: 1
        value: AudioService.volume * 100
        formatter: v => Math.round(v) + "%"
        onMoved: v => AudioService.setVolume(v / 100)
    }

    MenuButton {
        Layout.fillWidth: true
        icon: AudioService.muted ? "speaker" : "speaker-mute"
        text: AudioService.muted ? "Unmute output" : "Mute output"
        highlighted: AudioService.muted
        onClicked: AudioService.toggleMute()
    }

    // ── Input (microphone) ──────────────────────────────────────
    DeviceHeader {
        Layout.topMargin: Math.round(Theme.menuSpacing / 2)
        icon: AudioService.inputMuted ? "mic-mute" : "mic"
        title: "Input"
        device: AudioService.inputName
    }

    SliderRow {
        Layout.fillWidth: true
        enabled: !AudioService.live || AudioService.inputAvailable
        label: "Microphone"
        from: 0
        to: 100
        stepSize: 1
        value: AudioService.inputVolume * 100
        formatter: v => Math.round(v) + "%"
        onMoved: v => AudioService.setInputVolume(v / 100)
    }

    MenuButton {
        Layout.fillWidth: true
        enabled: !AudioService.live || AudioService.inputAvailable
        icon: AudioService.inputMuted ? "mic" : "mic-mute"
        text: AudioService.inputMuted ? "Unmute microphone" : "Mute microphone"
        highlighted: AudioService.inputMuted
        onClicked: AudioService.toggleInputMute()
    }

    // ── Backend ─────────────────────────────────────────────────
    SectionHeader {
        Layout.fillWidth: true
        Layout.topMargin: Math.round(Theme.menuSpacing / 2)
        text: "Audio backend"
    }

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
