import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// `qs -c quicky ipc call bar <function> [args]` — bind these in your mango config, e.g.
//   bind=SUPER,Escape,spawn,qs -c quicky ipc call bar closeMenus
//   bind=SUPER,comma,spawn,qs -c quicky ipc call bar toggleMenu settings
//   bind=SUPER,space,spawn,qs -c quicky ipc call bar toggleMenu launcher
// Menu names: settings launcher spotify layout volume brightness network bluetooth battery
// cpu ram gpu calendar power.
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
        PopupService.toggle(PopupService.makeId(name, focusedScreen()));
    }

    function closeMenus(): void {
        PopupService.close();
    }

    function applyPreset(name: string): void {
        ConfigService.applyPreset(name);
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
    //   bind=NONE,XF86AudioRaiseVolume,spawn,qs -c quicky ipc call bar volumeUp
    //   bind=NONE,XF86MonBrightnessDown,spawn,qs -c quicky ipc call bar brightnessDown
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

    function clearNotifications(): void {
        NotificationService.clearAll();
    }

    function resetSettings(): void {
        ConfigService.resetDefaults();
    }
}
