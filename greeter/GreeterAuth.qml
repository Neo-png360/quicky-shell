pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Greetd PAM authentication, session/user discovery, pre-launch unblur handoff,
// and system power actions. Safely falls back to preview mode when GREETD_SOCK is absent.
Singleton {
    id: root

    readonly property bool greetdAvailable: Greetd.available
    readonly property bool busy: _busy
    readonly property bool authenticated: _authenticated
    readonly property bool exiting: _exiting
    readonly property bool echoPrompt: _echoPrompt
    readonly property string promptLabel: _promptLabel
    readonly property string statusMessage: _statusMessage
    readonly property bool statusIsError: _statusIsError
    readonly property var sessions: _sessions
    readonly property var users: _users
    property int sessionIndex: 0
    property string username: ""

    readonly property var currentSession: (_sessions.length > 0 && sessionIndex >= 0 && sessionIndex < _sessions.length)
        ? _sessions[sessionIndex]
        : ({ id: "mango", name: "MangoWM", exec: "mango", type: "wayland", desktop: "mango", desktopNames: "mango:wlroots" })

    property bool _busy: false
    property bool _authenticated: false
    property bool _exiting: false
    property bool _awaitingPrompt: false
    property bool _echoPrompt: false
    property string _promptLabel: "Password"
    property string _statusMessage: ""
    property bool _statusIsError: false
    property string _pendingSecret: ""
    property var _sessions: [{ id: "mango", name: "MangoWM", exec: "mango", type: "wayland", desktop: "mango", desktopNames: "mango:wlroots" }]
    property var _users: []

    signal clearPassword()

    function selectSession(idx) {
        if (idx >= 0 && idx < root._sessions.length)
            root.sessionIndex = idx;
    }

    function submit(userInput, secretInput) {
        if (root._authenticated) return;
        const u = String(userInput ?? "").trim();
        const secret = String(secretInput ?? "");
        if (u === "") { root._setStatus("Enter a username", true); return; }
        root.username = u;
        root._setStatus("", false);

        if (!Greetd.available) {
            root._busy = true;
            root._authenticated = true;
            root._setStatus("Preview login — unblurring background…", false);
            previewResetTimer.restart();
            return;
        }
        if (root._awaitingPrompt && Greetd.state === GreetdState.Authenticating && Greetd.user === u) {
            root._busy = true; root._awaitingPrompt = false;
            Greetd.respond(secret);
            return;
        }
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession();
        root._busy = true; root._awaitingPrompt = false; root._echoPrompt = false;
        root._promptLabel = "Password"; root._pendingSecret = secret;
        Greetd.createSession(u);
    }

    function runPower(action) {
        const cmds = { suspend: ["systemctl", "suspend"], reboot: ["systemctl", "reboot"], poweroff: ["systemctl", "poweroff"] };
        if (!cmds[action]) return;
        if (!Greetd.available) { root._setStatus("Preview mode: would run systemctl " + action, false); return; }
        Quickshell.execDetached(cmds[action]);
    }

    function _setStatus(msg, isErr) {
        root._statusMessage = String(msg || "").trim();
        root._statusIsError = !!isErr;
    }

    function _shArg(str) {
        const s = String(str ?? "").trim();
        if (s === "") return "''";
        if (/^[A-Za-z0-9_./:=+-]+$/.test(s)) return s;
        return "'" + s.replace(/'/g, "'\\''") + "'";
    }

    function _launchNow() {
        const s = root.currentSession;
        const desktop = s.desktop || s.id || "mango";
        const desktopNames = s.desktopNames || desktop;
        const env = [
            "XDG_SESSION_TYPE=wayland",
            "XDG_CURRENT_DESKTOP=" + desktopNames,
            "XDG_SESSION_DESKTOP=" + desktop,
            "DESKTOP_SESSION=" + (s.id || desktop)
        ];
        // greetd joins cmd with spaces into `/bin/sh -c "exec ..."`, so invoke launch-session.sh
        // with POSIX-quoted args rather than nested `/bin/sh -c`.
        const wrapper = Quickshell.shellPath("launch-session.sh");
        const cmd = [root._shArg(wrapper), root._shArg(s.exec || "mango")];
        if (Greetd.state === GreetdState.ReadyToLaunch)
            Greetd.launch(cmd, env);
    }

    function _applyEnv(text) {
        try {
            const data = JSON.parse(text);
            if (Array.isArray(data.sessions) && data.sessions.length > 0) {
                root._sessions = data.sessions;
                const want = GreeterTheme.defaultSession.toLowerCase();
                const idx = want !== "" ? data.sessions.findIndex(s =>
                    String(s.id).toLowerCase() === want || String(s.name).toLowerCase() === want) : -1;
                root.sessionIndex = idx >= 0 ? idx : 0;
            }
            if (Array.isArray(data.users) && data.users.length > 0) {
                root._users = data.users;
                if (root.username === "") {
                    const def = GreeterTheme.defaultUser;
                    root.username = (def !== "" && data.users.some(u => u.username === def))
                        ? def : data.users[0].username;
                }
            } else if (root.username === "" && GreeterTheme.defaultUser !== "") {
                root.username = GreeterTheme.defaultUser;
            }
            if (Greetd.available && typeof data.lastError === "string" && data.lastError.trim() !== "")
                root._setStatus(data.lastError, true);
        } catch (e) { console.warn("[GreeterAuth] session list error:", e); }
    }

    Component.onCompleted: {
        if (GreeterTheme.defaultUser !== "") root.username = GreeterTheme.defaultUser;
        envProc.command = ["bash", Quickshell.shellPath("list-env.sh")];
        envProc.running = true;
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                if (root._pendingSecret !== "") {
                    const sec = root._pendingSecret; root._pendingSecret = "";
                    Greetd.respond(sec);
                } else {
                    root._busy = false; root._awaitingPrompt = true; root._echoPrompt = !!echoResponse;
                    root._promptLabel = String(message || "Password").replace(/:?\s*$/, "");
                    root.clearPassword();
                }
            } else if (message) {
                root._setStatus(message, !!error);
            }
        }
        function onAuthFailure(message) {
            root._busy = false; root._awaitingPrompt = false; root._pendingSecret = "";
            root._authenticated = false; root._exiting = false;
            root._setStatus(message || "Authentication failed — check username or password", true);
            root.clearPassword();
        }
        function onError(err) {
            root._busy = false; root._awaitingPrompt = false; root._pendingSecret = "";
            root._authenticated = false; root._exiting = false;
            root._setStatus(err || "Greetd connection error", true);
        }
        function onReadyToLaunch() {
            root._pendingSecret = ""; root._busy = true; root._authenticated = true;
            root._setStatus("Welcome back", false);
            // Stage 1: unblur wallpaper (240ms), Stage 2: soft fade (130ms), then launch.
            fadeTimer.restart();
            launchTimer.restart();
        }
    }

    Timer { id: fadeTimer; interval: 240; onTriggered: root._exiting = true }
    Timer { id: launchTimer; interval: 380; onTriggered: root._launchNow() }
    Timer {
        id: previewResetTimer; interval: 1800
        onTriggered: {
            root._busy = false; root._authenticated = false; root._exiting = false;
            root._setStatus("Preview mode (not running under greetd)", false);
        }
    }

    Process {
        id: envProc
        stdout: StdioCollector { onStreamFinished: root._applyEnv(String(this.text || "")) }
    }
}
