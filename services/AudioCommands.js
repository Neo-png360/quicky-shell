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

// Available output sinks or input sources (skips PulseAudio .monitor loopback sources).
function listDevices(backend, kind) {
    if (backend === "pipewire")
        return ["wpctl", "status"];
    return ["sh", "-c",
        "d=$(pactl get-default-" + kind + "); pactl list " + kind + "s | "
        + "awk -v d=\"$d\" '$1==\"Name:\"{id=$2; next} "
        + "$1==\"Description:\"{sub(/^[ \\t]*Description: /,\"\"); "
        + "if (id!=\"\" && id !~ /\\.monitor$/) printf \"%d\\t%s\\t%s\\n\", (id==d), id, $0}'"];
}

// -> [{ id: string, name: string, active: bool }]
function parseDevices(backend, kind, text) {
    const out = [];
    const lines = String(text || "").split("\n");
    if (backend === "pipewire") {
        const want = kind === "source" ? "Sources" : "Sinks";
        let inAudio = false, inSection = false;
        for (const raw of lines) {
            const line = raw.replace(/\r$/, "");
            if (/^Audio\b/.test(line)) { inAudio = true; inSection = false; continue; }
            if (inAudio && /^[A-Z]/.test(line)) { inAudio = false; inSection = false; continue; }
            if (!inAudio) continue;
            const hdr = /^[ │|]*[├└+|\\][─-]+\s*(.+?):\s*$/.exec(line);
            if (hdr) { inSection = hdr[1].trim() === want; continue; }
            if (!inSection) continue;
            const m = /^[ │|]*(\*)?\s*(\d+)\.\s+(.+?)(?:\s+\[vol:[^\]]*\])?\s*$/.exec(line);
            if (m)
                out.push({ id: m[2], name: m[3].trim(), active: m[1] === "*" });
        }
        return out;
    }
    for (const raw of lines) {
        const line = raw.replace(/\r$/, "");
        if (line === "") continue;
        const p = line.split("\t");
        if (p.length >= 3 && p[1] !== "")
            out.push({ id: p[1], name: p.slice(2).join("\t").trim(), active: p[0] === "1" });
    }
    return out;
}

function setDefault(backend, kind, id) {
    if (backend === "pipewire")
        return ["wpctl", "set-default", String(id)];
    return ["pactl", "set-default-" + kind, String(id)];
}
