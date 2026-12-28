pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Leaves a copy of the wallpaper, the color and the keyboards where the login screen can read them, as it runs before the session, with
// a user of its own that cannot enter the folders of anybody. install/modules/login.sh makes the folder; without it, nothing is done.
Singleton {
    id: root
    readonly property string look: JSON.stringify({
        wallpaper: Settings.wallpaper,
        accent: Settings.accent,
        keyboardLayouts: Keyboard.chosen,
        keyboardLayout: Keyboard.current,
        screenKeyboardSize: Settings.screenKeyboardSize
    })
    readonly property bool isReady: Settings.isLoaded && Umbriel.keyboardLayouts !== null
    onLookChanged: delay.restart()
    onIsReadyChanged: delay.restart()
    Timer {
        id: delay
        interval: 2000
        onTriggered: {
            if (root.isReady) {
                writer.exec(["sh", Quickshell.shellPath("login-look.sh"), Settings.wallpaper, root.look]);
            }
        }
    }
    Process { id: writer }
    // The installer has just made the folder.
    IpcHandler {
        target: "loginLook"
        function save() { delay.restart(); }
    }
}
