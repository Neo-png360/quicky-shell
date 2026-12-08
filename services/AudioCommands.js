.pragma library

// CLI command builders + parsers for the audio backends.
//   backend: "pipewire" (wpctl, WirePlumber) | "pulseaudio" (pactl; also works on pipewire-pulse)
//   kind:    "sink" (default output) | "source" (default input / microphone)
// Add a backend = add a branch to every function below + its id to `detectCommand`.

// Prints installed backends in live preference order (native PulseAudio or broken wpctl -> pulseaudio first).
var detectCommand = ["sh", "-c",
    "run() { if command -v timeout >/dev/null 2>&1; then timeout 1 \"$@\"; else \"$@\"; fi; }; "
    + "has_pw=0; has_pa=0; pw_ok=0; pa_ok=0; pa_native=0; "
    + "command -v wpctl >/dev/null 2>&1 && has_pw=1; "
    + "command -v pactl >/dev/null 2>&1 && has_pa=1; "
    + "if [ \"$has_pa\" = 1 ]; then "
    +   "info=$(run pactl info 2>/dev/null); "
    +   "if [ -n \"$info\" ]; then pa_ok=1; case \"$info\" in *[Pp]ipe[Ww]ire*) ;; *) pa_native=1 ;; esac; fi; "
    + "fi; "
    + "if [ \"$has_pw\" = 1 ] && [ \"$pa_native\" = 0 ]; then "
    +   "case \"$(run wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)\" in *Volume:*) pw_ok=1 ;; esac; "
    + "fi; "
    + "if [ \"$pa_native\" = 1 ] || { [ \"$pa_ok\" = 1 ] && [ \"$pw_ok\" = 0 ]; }; then "
    +   "[ \"$has_pa\" = 1 ] && echo pulseaudio; [ \"$has_pw\" = 1 ] && echo pipewire; "
    + "else "
    +   "[ \"$has_pw\" = 1 ] && echo pipewire; [ \"$has_pa\" = 1 ] && echo pulseaudio; "
    + "fi; true"];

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
    return ["sh", "-c", "pactl get-" + kind + "-volume " + t + " && pactl get-" + kind + "-mute " + t];
}

// -> { volume: 0..1, muted: bool } or null when the output is not understood.
function parseState(backend, text) {
    const s = String(text || "");
    if (backend === "pipewire") {
        const m = /Volume:\s*([0-9]+(?:[.,][0-9]+)?|\.[0-9]+)/.exec(s);
        return m ? { volume: parseFloat(m[1].replace(",", ".")), muted: s.indexOf("[MUTED]") >= 0 } : null;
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
        + "f && $1==\"Description:\"{sub(/^[ \\t]*Description:[ \\t]*/,\"\"); print; exit}'"];
}

function parseName(backend, text) {
    const s = String(text || "");
    if (backend === "pipewire") {
        const keys = ["node.description", "device.description", "node.nick", "media.name", "node.name"];
        for (const k of keys) {
            const re = new RegExp("(?:^|[\\s*])" + k.replace(/\./g, "\\.") + "\\s*=\\s*\"?([^\"\\r\\n]+?)\"?\\s*$", "m");
            const m = re.exec(s);
            if (m && m[1].trim() !== "")
                return m[1].trim();
        }
        return "";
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
        + "awk -v d=\"$d\" '/^(Sink|Source) #/{id=\"\"; next} "
        + "$1==\"Name:\"{id=$2; next} "
        + "$1==\"Description:\"{sub(/^[ \\t]*Description:[ \\t]*/,\"\"); "
        + "if (id!=\"\" && id !~ /\\.monitor$/) printf \"%d\\t%s\\t%s\\n\", (id==d), id, $0; id=\"\"}'"];
}

// -> [{ id: string, name: string, active: bool }]
function parseDevices(backend, kind, text) {
    const out = [];
    const lines = String(text || "").split("\n");
    if (backend === "pipewire") {
        const want = kind === "source" ? "Sources" : "Sinks";
        const filterTag = kind === "source" ? "[Audio/Source]" : "[Audio/Sink]";
        let inAudio = false, section = "";
        for (const raw of lines) {
            const line = raw.replace(/\r$/, "");
            if (/^\s*Audio\s*$/.test(line)) { inAudio = true; section = ""; continue; }
            if (inAudio && /^[A-Z]/.test(line)) { inAudio = false; section = ""; continue; }
            if (!inAudio) continue;
            // Match UTF-8 (├─/└─), ASCII (|-/+-/\-), and GLib C-locale fallback (??) headers.
            const hdr = /^[\s│|?]*[├└+|\\?][─?-]+\s*([A-Za-z][A-Za-z ]*?):\s*$/.exec(line);
            if (hdr) { section = hdr[1].trim(); continue; }
            if (section !== want && section !== "Filters") continue;
            const m = /^[\s│|?]*(\*)?\s*(\d+)\.\s+(.+?)\s*$/.exec(line);
            if (!m) continue;
            let name = m[3].replace(/\s*\[vol:[^\]]*\]/g, "").trim();
            if (section === "Filters") {
                if (name.indexOf(filterTag) < 0) continue;
                name = name.replace(filterTag, "").trim();
            }
            if (name !== "")
                out.push({ id: m[2], name: name, active: m[1] === "*" });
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

function deviceSig(list) {
    return list.map(d => d.id + "\u0001" + d.name + "\u0001" + (d.active ? "1" : "0")).join("\u0002");
}
