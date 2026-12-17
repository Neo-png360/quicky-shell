pragma Singleton

import QtQuick
import Quickshell

// Virtual on-screen keyboard state and Wayland key injection (`wtype` preferred, `ydotool` fallback).
// Also tracks an active internal Quicky TextInput as a fallback when neither tool is installed.
Singleton {
    id: root

    readonly property bool visible: _visible
    readonly property string screenName: _screenName
    readonly property bool autoShow: !!ConfigService.options.oskAutoShow
    readonly property string layer: _layer                 // "alpha" | "sym"
    readonly property bool shift: _shift
    readonly property bool capsLock: _capsLock
    readonly property bool ctrl: _ctrl
    readonly property bool alt: _alt
    readonly property bool superKey: _superKey
    readonly property bool shifted: _shift || _capsLock
    readonly property string backend: {
        if (TouchService.hasWtype) return "wtype";
        if (TouchService.hasYdotool) return "ydotool";
        return "none";
    }

    // Updated live by KeyboardWindow so DropdownPopup can punch a click-through cutout.
    property real panelWidth: 0
    property real panelHeight: 0
    property real bottomMargin: Math.max(Theme.edgeMargin, 6)
    readonly property real reservedBottom: visible && panelHeight > 0
        ? panelHeight + bottomMargin + Math.round(6 * Theme.fontScale) : 0

    property bool _visible: false
    property bool _openedByAuto: false
    property string _openedForPopup: ""
    property string _screenName: ""
    property string _layer: "alpha"
    property bool _shift: false
    property bool _capsLock: false
    property bool _ctrl: false
    property bool _alt: false
    property bool _superKey: false
    property var _activeInput: null

    function _resolveScreen(name) {
        const s = String(name ?? "").trim();
        if (s !== "") return s;
        if (TouchService.targetOutput !== "") return TouchService.targetOutput;
        if (MangoService.focusedMonitor !== "") return MangoService.focusedMonitor;
        return Quickshell.screens.length > 0 ? String(Quickshell.screens[0]?.name ?? "") : "";
    }

    function shownOnScreen(name) {
        if (!root._visible) return false;
        const target = root._screenName !== "" ? root._screenName : root._resolveScreen("");
        return target === "" || target === name;
    }

    function show(screen, auto) {
        root._screenName = root._resolveScreen(screen);
        root._openedByAuto = !!auto;
        root._openedForPopup = auto ? String(PopupService.activeId ?? "") : "";
        root._visible = true;
    }

    function hide() {
        root._visible = false;
        root._openedByAuto = false;
        root._openedForPopup = "";
        root._clearOneShotModifiers();
    }

    function hideIfAuto() {
        if (root._visible && root._openedByAuto) root.hide();
    }

    function toggle(screen) {
        if (root._visible) root.hide();
        else root.show(screen, false);
    }

    function requestShow(screen, fromTouch) {
        if (!root.autoShow) return;
        if (!fromTouch && !TouchService.tabletMode) return;
        if (root._visible) {
            if (screen) root._screenName = root._resolveScreen(screen);
            return;
        }
        root.show(screen, true);
    }

    function registerInput(input) { root._activeInput = input; }
    function unregisterInput(input) { if (root._activeInput === input) root._activeInput = null; }

    function setLayer(name) {
        root._layer = name === "sym" ? "sym" : "alpha";
        root._shift = false;
    }

    function toggleLayer() { root.setLayer(root._layer === "alpha" ? "sym" : "alpha"); }

    function toggleShift(lock) {
        if (lock) {
            root._capsLock = !root._capsLock;
            root._shift = false;
        } else if (root._capsLock) {
            root._capsLock = false;
            root._shift = false;
        } else {
            root._shift = !root._shift;
        }
    }

    function toggleModifier(mod) {
        if (mod === "ctrl") root._ctrl = !root._ctrl;
        else if (mod === "alt") root._alt = !root._alt;
        else if (mod === "super") root._superKey = !root._superKey;
        else if (mod === "caps") root.toggleShift(true);
    }

    function _clearOneShotModifiers() {
        root._shift = false;
        root._ctrl = false;
        root._alt = false;
        root._superKey = false;
    }

    function sendText(text) {
        const ch = String(text ?? "");
        if (ch === "") return;
        const hasMod = root._ctrl || root._alt || root._superKey;
        if (root.backend === "wtype") {
            const args = ["wtype"];
            if (hasMod) {
                if (root._ctrl) args.push("-M", "ctrl");
                if (root._alt) args.push("-M", "alt");
                if (root._superKey) args.push("-M", "logo");
                args.push("-k", ch.length === 1 ? ch.toLowerCase() : ch);
                if (root._superKey) args.push("-m", "logo");
                if (root._alt) args.push("-m", "alt");
                if (root._ctrl) args.push("-m", "ctrl");
            } else {
                args.push("--", ch);
            }
            Quickshell.execDetached(args);
        } else if (root.backend === "ydotool" && !hasMod) {
            Quickshell.execDetached(["ydotool", "type", "--key-delay", "0", "--", ch]);
        } else if (root._activeInput && root._activeInput.activeFocus) {
            root._activeInput.insert(root._activeInput.cursorPosition, ch);
        }
        root._clearOneShotModifiers();
    }

    function sendKey(keysym) {
        const k = String(keysym ?? "").trim();
        if (k === "") return;
        if (root.backend === "wtype") {
            const args = ["wtype"];
            if (root._ctrl) args.push("-M", "ctrl");
            if (root._alt) args.push("-M", "alt");
            if (root._superKey) args.push("-M", "logo");
            if (root._shift) args.push("-M", "shift");
            args.push("-k", k);
            if (root._shift) args.push("-m", "shift");
            if (root._superKey) args.push("-m", "logo");
            if (root._alt) args.push("-m", "alt");
            if (root._ctrl) args.push("-m", "ctrl");
            Quickshell.execDetached(args);
        } else if (root._activeInput && root._activeInput.activeFocus) {
            const inp = root._activeInput;
            if (k === "BackSpace" && inp.cursorPosition > 0)
                inp.remove(inp.cursorPosition - 1, inp.cursorPosition);
            else if (k === "Delete" && inp.cursorPosition < inp.length)
                inp.remove(inp.cursorPosition, inp.cursorPosition + 1);
            else if (k === "space")
                inp.insert(inp.cursorPosition, " ");
            else if (k === "Left" && inp.cursorPosition > 0)
                inp.cursorPosition -= 1;
            else if (k === "Right" && inp.cursorPosition < inp.length)
                inp.cursorPosition += 1;
            else if (k === "Return")
                inp.accepted();
        }
        if (k !== "BackSpace" && k !== "Delete" && k !== "Left" && k !== "Right" && k !== "Up" && k !== "Down")
            root._clearOneShotModifiers();
    }

    Connections {
        target: PopupService
        function onActiveIdChanged() {
            if (root._visible && root._openedByAuto && root._openedForPopup !== ""
                    && PopupService.activeId !== root._openedForPopup) {
                root.hide();
            }
        }
    }
}
