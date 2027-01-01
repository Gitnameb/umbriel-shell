//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
// Basic shell for Umbriel. Each piece lives in its own file; this one only puts them together.
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }
    Variants {
        // Not before knowing where it goes and how it looks: the space that it takes at first would stay.
        model: Settings.isLoaded ? Quickshell.screens : []
        Bar { launcherOpen: launcher.visible; screensAreOff: autoLock.screensAreOff; onLauncherRequested: tab => launcher.request(tab); onLauncherDismissed: launcher.visible = false }
    }
    // Umbriel puts what is in fullscreen over the bar, which is what a video or a game needs. With the launcher open, and for a
    // moment before it, there is another one above: the first cannot be raised, as a covered window is not asked to paint and does not attend to changes.
    Variants {
        model: !Settings.isLoaded ? [] : Quickshell.screens.filter(s => Umbriel.hasFullscreen(s.name) && (launcher.visible || glance.isOn && s.name === Umbriel.focusedOutput))
        Bar { isRaised: true; onUsed: glance.again(); launcherOpen: launcher.visible; onLauncherRequested: tab => launcher.request(tab); onLauncherDismissed: launcher.visible = false }
    }
    Launcher { id: launcher }
    // Over what is in fullscreen, Super shows only the bar at first, to look at the time without stopping the game. It stays
    // while it is in use.
    Timer {
        id: glance
        property bool isOn: false
        interval: 3000
        running: isOn && Menus.open === null
        onTriggered: isOn = false
        function again() {
            if (running) {
                restart();
            }
        }
    }
    NotificationPopups {}
    LevelPopup { launcherOpen: launcher.visible }
    BatteryAlerts {}
    HeatAlerts {}
    AppTheme {}
    AutoOff {}
    BluetoothReconnect {}
    AutoLock { id: autoLock }
    BluetoothPrompt {}
    PolkitPrompt { id: polkit }
    DiskPassword {}
    ProgramInstaller { isHidden: polkit.isAsking }
    ScreenPrompt {}
    ScreenKeyboardPanel { onSettingsRequested: launcher.openKeyboardSettings() }
    ScreenKeyboardRoom {}

    // Singletons only start when something uses them, and these cannot wait for the launcher.
    readonly property var started: [Keyboard.current, NightLight.isOn, Appearance.accent, UmbrielSettings.chosen, Screens.known, WindowRules.windows, VirtualScreen.isOn, Clipboard.entries, LoginLook.look, Brightness.value, PinnedApps.installed, GoogleCalendar.isLinked, Alarms.isRinging]

    // qs -p ~/shell ipc call launcher toggle, or open with the key of a tab in Launcher.qml
    IpcHandler {
        target: "launcher"
        function toggle(): void {
            const isFirst = !launcher.visible && !glance.isOn && Umbriel.hasFullscreen(Umbriel.focusedOutput);
            if (!isFirst) {
                launcher.toggle();
            }
            glance.isOn = isFirst;
        }
        function open(tab: string): void { launcher.toggle(tab); }
    }
    // qs -p ~/shell ipc call music toggle, next or previous
    IpcHandler {
        target: "music"
        function toggle(): void { Music.toggle(); }
        function next(): void { Music.next(); }
        function previous(): void { Music.previous(); }
    }
    // qs -p ~/shell ipc call brightness up or down
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.step(1); }
        function down(): void { Brightness.step(-1); }
    }
    // lock.sh could not lock the screen.
    IpcHandler {
        target: "lock"
        function failed(): void {
            Quickshell.execDetached(["notify-send", "-u", "critical", "-i", "dialog-error", Translations.t.lockFailed, Translations.t.lockFailedAbout]);
        }
    }
    // What edit-as-admin.py says.
    IpcHandler {
        target: "admin"
        function text(key: string): string { return key.startsWith("admin") ? Translations.t[key] ?? "" : ""; }
    }
    // qs -p ~/shell ipc call clock stop or snooze, for the alarm that rings
    IpcHandler {
        target: "clock"
        function stop(): void { Alarms.stop(); }
        function snooze(): void { Alarms.snooze(); }
    }
    IpcHandler {
        target: "battery"
        function preview(): void { Battery.simulate(0.73, false); }
        function stop(): void { Battery.preview = null; }
    }
    IpcHandler {
        target: "light"
        function preview(): void { Brightness.simulateLight(); }
        function stop(): void { Brightness.stopSimulation(); }
    }
    IpcHandler {
        target: "mobile"
        function preview(): void { Mobile.simulate(true); }
        function stop(): void { Mobile.preview = null; }
    }
    // qs -p ~/shell ipc call keyboard toggle
    IpcHandler {
        target: "keyboard"
        function toggle(): void { ScreenKeyboard.toggle(); }
    }
    // qs -p ~/shell ipc call wallpaper set /path/to/image
    IpcHandler {
        target: "wallpaper"
        function set(path: string): void { Settings.wallpaper = path; }
    }
}
