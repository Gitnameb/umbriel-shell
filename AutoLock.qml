import QtQuick
import Quickshell
import Quickshell.Wayland

// Locks the session, turns the screens off and suspends the computer when nobody uses the computer. Programs that show a video or a presentation can
// prevent it, and so does anything in fullscreen: a game may be played with a controller, which does not count as use.
Scope {
    id: root
    readonly property bool isAllowed: Settings.isLoaded && InUse.awakeRequests === 0 && !Quickshell.screens.some(s => Umbriel.hasFullscreen(s.name))

    IdleMonitor {
        enabled: root.isAllowed && Settings.lockAfter > 0
        timeout: Settings.lockAfter * 60
        onIsIdleChanged: {
            if (isIdle) {
                Quickshell.execDetached([Quickshell.shellPath("lock.sh")]);
            }
        }
    }
    readonly property bool screensAreOff: screenOff.isOff
    // An alarm turns them on.
    ScreenOff { id: screenOff; minutes: Settings.screenOffAfter; isAllowed: root.isAllowed && !Alarms.isRinging }
    AutoSuspend { isAllowed: root.isAllowed }
}
