import QtQuick
import Quickshell
import Quickshell.Wayland

// Turns the screens off after some minutes without use, and on again with any key or movement.
Scope {
    id: root
    // 0 is never.
    property real minutes: 0
    property bool isAllowed: true
    readonly property bool isOff: idle.isIdle

    IdleMonitor {
        id: idle
        enabled: root.isAllowed && root.minutes > 0
        timeout: root.minutes * 60
        onIsIdleChanged: {
            // Not the virtual one, which somebody may be watching from somewhere else.
            for (const screen of Quickshell.screens.filter(s => s.name !== Umbriel.virtualOutput)) {
                Umbriel.action(isIdle ? "dpms-off" : "dpms-on", { output: screen.name });
            }
        }
    }
}
