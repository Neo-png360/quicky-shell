.pragma library

// CLI command builders + parsers for the audio backends.
//   backend: "pipewire" (wpctl, WirePlumber) | "pulseaudio" (pactl; also works on pipewire-pulse)
//   kind:    "sink" (default output) | "source" (default input / microphone)
// Add a backend = add a branch to every function below + its id to `detectCommand`.

// Prints one backend id per line for every CLI tool found, in order of preference.
var detectCommand = ["sh", "-c",
    "command -v wpctl >/dev/null 2>&1 && echo pipewire; "
    + "command -v pactl >/dev/null 2>&1 && echo pulseaudio; true"];

var labels = {
    "pipewire": "PipeWire (wpctl)",
    "pulseaudio": "PulseAudio (pactl)",
    "none": "None"
};

function target(backend, kind) {
    if (backend === "pipewire")
        return kind === "source" ? "@DEFAULT_AUDIO_SOURCE@" : "@DEFAULT_AUDIO_SINK@";
    return kind === "source" ? "@DEFAULT_SOURCE@" : "@DEFAULT_SINK@";
}

// Volume + mute state of the default device.
function getState(backend, kind) {
    const t = target(backend, kind);
    if (backend === "pipewire")
        return ["wpctl", "get-volume", t];
    return ["sh", "-c", "pactl get-" + kind + "-volume " + t + "; pactl get-" + kind + "-mute " + t];
}

// -> { volume: 0..1, muted: bool } or null when the output is not understood.
function parseState(backend, text) {
    const s = String(text || "");
    if (backend === "pipewire") {
        const m = /Volume:\s*([0-9]*\.?[0-9]+)/.exec(s);
        return m ? { volume: parseFloat(m[1]), muted: s.indexOf("[MUTED]") >= 0 } : null;
    }
    const v = /\/\s*(\d+)%/.exec(s);          // "Volume: front-left: 29491 /  45% / ..."
    return v ? { volume: parseInt(v[1], 10) / 100, muted: /Mute:\s*yes/i.test(s) } : null;
}

// Human-readable name of the default device.
function getName(backend, kind) {
    if (backend === "pipewire")
        return ["wpctl", "inspect", target(backend, kind)];
    return ["sh", "-c",
        "d=$(pactl get-default-" + kind + "); pactl list " + kind + "s | "
        + "awk -v d=\"$d\" '$1==\"Name:\"{f=($2==d)} "
        + "f && $1==\"Description:\"{sub(/^[ \\t]*Description: /,\"\"); print; exit}'"];
}

function parseName(backend, text) {
    const s = String(text || "");
    if (backend === "pipewire") {
        const m = /node\.description\s*=\s*"([^"]*)"/.exec(s) || /node\.nick\s*=\s*"([^"]*)"/.exec(s);
        return m ? m[1] : "";
    }
    return s.split("\n")[0].trim();
}

function setVolume(backend, kind, v) {
    const t = target(backend, kind);
    if (backend === "pipewire")
        return ["wpctl", "set-volume", "-l", "1.0", t, v.toFixed(3)];
    return ["pactl", "set-" + kind + "-volume", t, Math.round(v * 100) + "%"];
}

function setMuted(backend, kind, muted) {
    const t = target(backend, kind);
    if (backend === "pipewire")
        return ["wpctl", "set-mute", t, muted ? "1" : "0"];
    return ["pactl", "set-" + kind + "-mute", t, muted ? "1" : "0"];
}
