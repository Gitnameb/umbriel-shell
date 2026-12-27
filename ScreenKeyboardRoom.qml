import QtQuick
import Quickshell
import Quickshell.Wayland

// Makes the windows shrink for the on-screen keyboard when the bar is at the top; at the bottom, the bar does it. It shows nothing.
PanelWindow {
    visible: Settings.barIsOnTop && Settings.screenKeyboardMakesRoom && ScreenKeyboard.reservedHeight > 0
    screen: Quickshell.screens.find(s => s.name === ScreenKeyboard.output) ?? Quickshell.screens[0]
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 1
    exclusiveZone: ScreenKeyboard.reservedHeight
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "shell-keyboard-room"
}
