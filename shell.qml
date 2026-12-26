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
        model: Quickshell.screens
        Bar { launcherOpen: launcher.visible; onLauncherRequested: tab => launcher.toggle(tab) }
    }
    Launcher { id: launcher }
    NotificationPopups {}
    BatteryAlerts {}
    BluetoothPrompt {}

    // Singletons only start when something uses them, and the keyboard cannot wait for the launcher.
    readonly property string keyboardLayout: Keyboard.current

    // qs -p ~/shell ipc call launcher toggle
    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(); }
    }
    // qs -p ~/shell ipc call wallpaper set /path/to/image
    IpcHandler {
        target: "wallpaper"
        function set(path: string): void { Settings.wallpaper = path; }
    }
}
