import QtQuick
import Quickshell

// What to do with the session and the computer, next to its button in the launcher.
LauncherMenu {
    id: root
    // Restart and shut down ask for a second click.
    property string confirming: ""
    signal chosen()

    gravity: Edges.Top | Edges.Right
    onVisibleChanged: confirming = ""

    component Option: ShellButton {
        width: 200
        maxWidth: width
        height: 34
        focusable: true
    }
    Option {
        glyph: "lock"
        text: Translations.t.lock
        shortcut: Shortcuts.of("/lock.sh")
        onClicked: { root.chosen(); Quickshell.execDetached([Quickshell.shellPath("lock.sh")]); }
    }
    Option {
        visible: Suspend.canSuspend
        glyph: "moon"
        text: Translations.t.suspend
        onClicked: { root.chosen(); Quickshell.execDetached([Quickshell.shellPath("suspend.sh")]); }
    }
    Option {
        glyph: "log-out"
        text: Translations.t.logOut
        shortcut: Shortcuts.of("session-quit")
        // Umbriel already asks for confirmation.
        onClicked: { root.chosen(); Umbriel.action("session-quit"); }
    }
    Repeater {
        model: [
            { command: "reboot", glyph: "restart", name: Translations.t.restart },
            { command: "poweroff", glyph: "power", name: Translations.t.shutDown }
        ]
        Option {
            required property var modelData
            readonly property bool armed: root.confirming === modelData.command
            glyph: modelData.glyph
            text: armed ? Translations.t.confirm.arg(modelData.name) : modelData.name
            textColor: armed ? Theme.warning : Theme.text
            onClicked: {
                if (armed) {
                    Quickshell.execDetached(["systemctl", modelData.command]);
                } else {
                    root.confirming = modelData.command;
                }
            }
        }
    }
}
