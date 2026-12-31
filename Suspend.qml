pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Suspending the computer: whether it can, and after how long without use. AutoSuspend.qml does it.
Singleton {
    id: root
    // It does not change.
    property bool canSuspend: false
    // Without a choice, only what runs on a battery does it. Not with the one that is simulated.
    readonly property real usual: Battery.available && Battery.preview === null ? 30 : 0
    readonly property real minutes: !canSuspend ? 0 : Settings.suspendAfter >= 0 ? Settings.suspendAfter : usual

    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanSuspend"]
        stdout: StdioCollector { onStreamFinished: root.canSuspend = text.includes('"yes"') }
    }
}
