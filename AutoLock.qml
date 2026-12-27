import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Locks the session and turns the screens off when nobody uses the computer. Programs that show a video or a presentation can
// prevent it, and so does anything in fullscreen: a game may be played with a controller, which does not count as use.
Scope {
    id: root
    // How many programs ask to stay awake.
    property int requests: 0
    readonly property bool isAllowed: Settings.isLoaded && requests === 0 && !Quickshell.screens.some(s => Umbriel.hasFullscreen(s.name))

    Process {
        id: keepAwake
        running: Settings.isLoaded
        command: ["python3", Quickshell.shellPath("keep-awake.py")]
        stdout: SplitParser { onRead: line => root.requests = Number(line) }
        onExited: {
            root.requests = 0;
            again.restart();
        }
    }
    Timer { id: again; interval: 10000; onTriggered: keepAwake.running = true }

    IdleMonitor {
        enabled: root.isAllowed && Settings.lockAfter > 0
        timeout: Settings.lockAfter * 60
        onIsIdleChanged: {
            if (isIdle) {
                Quickshell.execDetached([Quickshell.shellPath("lock.sh")]);
            }
        }
    }
    ScreenOff { minutes: Settings.screenOffAfter; isAllowed: root.isAllowed }
}
