import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// `quicky ipc call bar <function> [args]` — bind these in your mango config, e.g.
//   bindr=SUPER,Super_L,spawn,quicky ipc call bar toggleMenu start
//   bind=SUPER,Escape,spawn,quicky ipc call bar toggleMenu settings
//   bind=SUPER,space,spawn,quicky ipc call bar toggleMenu launcher
//   bind=SUPER,v,spawn,quicky ipc call bar toggleMenu clipboard
//   bind=SUPER,h,spawn,quicky ipc call bar toggleMenu notifications
//   bind=SUPER,p,spawn,quicky ipc call bar togglePower
//   bind=SUPER+SHIFT,s,spawn,quicky screenshot
//   bind=SUPER,Tab,spawn,quicky ipc call bar nextWorkspace
//   bind=SUPER+SHIFT,Tab,spawn,quicky ipc call bar prevWorkspace
// Menu names: start settings launcher spotify clipboard layout volume brightness network bluetooth
// battery monitor (or cpu/ram/gpu) calendar powerProfile notifications powerOverlay.
// NOTE: menus are overlay layer surfaces that request exclusive keyboard focus; a compositor
// may refuse focus that wasn't triggered by a click, so a menu opened from a keybind could
// close immediately on some setups.
IpcHandler {
    target: "bar"

    function focusedScreen(): string {
        if (MangoService.focusedMonitor !== "")
            return MangoService.focusedMonitor;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    function toggleMenu(name: string): void {
        const target = (name === "cpu" || name === "ram" || name === "gpu") ? "monitor" : name;
        PopupService.toggle(PopupService.makeId(target, focusedScreen()));
    }

    function togglePower(): void {
        PopupService.toggle(PopupService.makeId("powerOverlay", focusedScreen()));
    }

    function nextWorkspace(): void {
        if (ConfigService.options.superTabWorkspaceScroll)
            MangoService.cycleTag(focusedScreen(), 1);
    }

    function prevWorkspace(): void {
        if (ConfigService.options.superTabWorkspaceScroll)
            MangoService.cycleTag(focusedScreen(), -1);
    }

    // mode: region | copy | full | all | window | edit
    function screenshot(mode: string): void {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/screenshot.sh"), mode || "region"]);
    }

    function closeMenus(): void {
        PopupService.close();
    }

    function applyPreset(name: string): void {
        ConfigService.applyPreset(name);
    }

    // value: global UI scale factor (0.5..2.0, default 1.0)
    function setScale(value: real): void {
        const s = Number(value);
        if (!isFinite(s)) return;
        ConfigService.set("uiScale", Math.round(Math.max(0.5, Math.min(2.0, s)) * 100) / 100);
    }

    // name: power-saver | balanced | performance
    function setPowerProfile(name: string): void {
        PowerProfileService.set(name);
    }

    function cyclePowerProfile(): void {
        PowerProfileService.cycle();
    }

    function toggleBluetooth(): void {
        BluetoothService.toggle();
    }

    // Media keys with the on-screen meter (5 % steps; no negative arguments, which the
    // `qs ipc call` command line could read as flags), e.g.
    //   bind=NONE,XF86AudioRaiseVolume,spawn,quicky ipc call bar volumeUp
    //   bind=NONE,XF86MonBrightnessDown,spawn,quicky ipc call bar brightnessDown
    function volumeUp(): void {
        AudioService.changeVolume(0.05);
        OsdService.show("volume", focusedScreen());
    }

    function volumeDown(): void {
        AudioService.changeVolume(-0.05);
        OsdService.show("volume", focusedScreen());
    }

    function toggleMute(): void {
        AudioService.toggleMute();
        OsdService.show("volume", focusedScreen());
    }

    function brightnessUp(): void {
        BrightnessService.changeBrightness(0.05);
        OsdService.show("brightness", focusedScreen());
    }

    function brightnessDown(): void {
        BrightnessService.changeBrightness(-0.05);
        OsdService.show("brightness", focusedScreen());
    }

    function kbdBacklightUp(): void {
        KeyboardBacklightService.changeLevel(0.2);
        OsdService.show("kbd-backlight", focusedScreen());
    }

    function kbdBacklightDown(): void {
        KeyboardBacklightService.changeLevel(-0.2);
        OsdService.show("kbd-backlight", focusedScreen());
    }

    function toggleKbdBacklight(): void {
        KeyboardBacklightService.toggle();
        OsdService.show("kbd-backlight", focusedScreen());
    }

    function toggleAutoRotate(): void {
        RotationService.toggle();
    }

    // name: normal | 90 | 180 | 270 | left-up | right-up | bottom-up
    function setOrientation(name: string): void {
        RotationService.setOrientation(name);
    }

    function toggleKeyboard(): void {
        KeyboardService.toggle(focusedScreen());
    }

    function showKeyboard(): void {
        KeyboardService.show(focusedScreen(), false);
    }

    function hideKeyboard(): void {
        KeyboardService.hide();
    }

    // state: on | off | toggle (called by MangoWM switchbind tablet_on / tablet_off)
    function setTabletMode(state: string): void {
        const s = String(state ?? "").trim().toLowerCase();
        if (s === "toggle") TouchService.toggleTabletMode();
        else TouchService.setTabletMode(s === "on" || s === "1" || s === "true");
    }

    function clearNotifications(): void {
        NotificationService.clearAll();
    }

    function clearClipboard(): void {
        ClipboardService.clear();
    }

    function toggleWidgets(): void {
        WidgetService.toggleEnabled();
    }

    function toggleWidgetsLock(): void {
        WidgetService.toggleLocked();
    }

    function resetWidgets(): void {
        WidgetService.resetAll();
    }

    function resetSettings(): void {
        ConfigService.resetDefaults();
    }
}
