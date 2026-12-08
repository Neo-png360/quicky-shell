pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "audio"
import "AudioCommands.js" as Cmd

// Default output + input (microphone). Backend is auto-detected (wpctl → PipeWire,
// pactl → PulseAudio / pipewire-pulse) or forced via ConfigService.options.audioBackend.
// With liveAudio off, or no tool found, both channels keep inert local state.
Singleton {
    id: root

    readonly property bool live: ConfigService.options.liveAudio
    readonly property string backendSetting: ConfigService.options.audioBackend   // auto|pipewire|pulseaudio
    readonly property var availableBackends: _detected      // e.g. ["pipewire", "pulseaudio"]
    readonly property bool detecting: detectProc.running
    readonly property string backend: {
        if (!live)
            return "none";
        if (backendSetting === "auto")
            return _detected[_autoIndex] ?? _detected[0] ?? "none";
        return _detected.indexOf(backendSetting) >= 0 ? backendSetting : "none";
    }
    readonly property string backendLabel: Cmd.labels[backend] ?? backend

    // ── Output (default sink) ───────────────────────────────────
    readonly property real volume: outCh.volume
    readonly property bool muted: outCh.muted
    readonly property string deviceName: outCh.deviceName
    readonly property var outputs: outCh.devices

    // ── Input (default source / microphone) ─────────────────────
    readonly property bool inputAvailable: inCh.available
    readonly property real inputVolume: inCh.volume
    readonly property bool inputMuted: inCh.muted
    readonly property string inputName: inCh.deviceName
    readonly property var inputs: inCh.devices

    property var _detected: []
    property int _autoIndex: 0
    property int _menuOpenCount: 0
    readonly property bool _detailActive: _menuOpenCount > 0

    onBackendSettingChanged: root._autoIndex = 0

    function setMenuOpen(open) {
        const prev = root._menuOpenCount;
        root._menuOpenCount = Math.max(0, prev + (open ? 1 : -1));
        if (prev === 0 && root._menuOpenCount > 0) {
            if (outCh.failed && root.backendSetting === "auto")
                root.redetect();
            outCh.refresh(true);
            inCh.refresh(true);
        } else if (prev > 0 && root._menuOpenCount === 0) {
            outCh.clearDevices();
            inCh.clearDevices();
        }
    }

    function setVolume(v) { outCh.setVolume(v); }
    function changeVolume(delta) { outCh.setVolume(outCh.volume + (Number(delta) || 0)); }
    function setMuted(b) { outCh.setMuted(b); }
    function toggleMute() { outCh.toggleMute(); }
    function setDefaultOutput(id) { outCh.setDefault(id); }

    function setInputVolume(v) { inCh.setVolume(v); }
    function changeInputVolume(delta) { inCh.setVolume(inCh.volume + (Number(delta) || 0)); }
    function setInputMuted(b) { inCh.setMuted(b); }
    function toggleInputMute() { inCh.toggleMute(); }
    function setDefaultInput(id) { inCh.setDefault(id); }

    // "auto" | "pipewire" | "pulseaudio"
    function setBackend(name) { ConfigService.set("audioBackend", name); }

    function refresh() {
        outCh.refresh();
        inCh.refresh();
    }

    // Re-scan installed audio tools and active audio server.
    function redetect() {
        root._autoIndex = 0;
        if (!detectProc.running)
            detectProc.running = true;
    }

    AudioChannel {
        id: outCh
        kind: "sink"
        backend: root.backend
        pollState: root._detailActive || ConfigService.statusBadgeShown("volume")
        pollName: root._detailActive
        placeholderName: !root.live ? "Audio control off" : root.backend === "none" ? "No audio tool found" : "No output device"
        onFailStreakChanged: {
            if (root.backendSetting !== "auto" || outCh.failStreak < 2 || root._detected.length < 2)
                return;
            const next = (root._autoIndex + 1) % root._detected.length;
            console.warn("[AudioService]", root.backend, "failed; trying", root._detected[next]);
            root._autoIndex = next;
        }
    }

    AudioChannel {
        id: inCh
        kind: "source"
        backend: root.backend
        pollState: root._detailActive
        pollName: root._detailActive
        placeholderName: !root.live ? "Audio control off" : root.backend === "none" ? "No audio tool found" : "No input device"
    }

    // Installed CLI tools ordered by active audio server (PulseAudio vs PipeWire).
    Process {
        id: detectProc
        command: Cmd.detectCommand
        environment: ({ LC_ALL: "C.UTF-8" })
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root._autoIndex = 0;
                root._detected = String(this.text).split("\n").map(s => s.trim())
                    .filter(s => s === "pipewire" || s === "pulseaudio");
                if (root._detected.length === 0)
                    console.warn("[AudioService] neither wpctl nor pactl found; volume stays local");
            }
        }
    }
}
