//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
// Basic shell for Umbriel. Each piece lives in its own file; this one only puts them together.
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
        Bar { launcherOpen: launcher.visible; screensAreOff: autoLock.screensAreOff; onLauncherRequested: tab => launcher.toggle(tab) }
    }
    Launcher { id: launcher }
    NotificationPopups {}
    LevelPopup { launcherOpen: launcher.visible }
    BatteryAlerts {}
    HeatAlerts {}
    AppTheme {}
    AutoOff {}
    AutoLock { id: autoLock }
    BluetoothPrompt {}
    ScreenPrompt {}
    ScreenKeyboardPanel {}
    ScreenKeyboardRoom {}

    // Singletons only start when something uses them, and these cannot wait for the launcher.
    readonly property var started: [Keyboard.current, NightLight.isOn, Appearance.accent, UmbrielSettings.chosen, WindowRules.windows, VirtualScreen.isOn, Clipboard.entries, LoginLook.look]

    // qs -p ~/shell ipc call launcher toggle, or open with the key of a tab in Launcher.qml
    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(); }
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
