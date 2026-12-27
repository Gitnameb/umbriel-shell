pragma Singleton
import QtQuick
import Quickshell

// Colors and sizes for the whole shell. The colors follow Umbriel's.
Singleton {
    readonly property color background: "#141419"
    // Of the panels: the background, that lets what is behind through when there is transparency.
    readonly property color panel: Qt.alpha(background, Appearance.opacity)
    readonly property color panelBorder: Qt.alpha("#32323e", Appearance.opacity)
    // Over a panel: with transparency they lighten whatever shows through.
    readonly property color surface: Appearance.isTransparent ? Qt.rgba(0.6, 0.6, 0.64, 0.09) : solidSurface
    readonly property color highlight: Appearance.isTransparent ? Qt.rgba(0.6, 0.6, 0.64, 0.23) : "#32323e"
    // For what has no panel behind.
    readonly property color solidSurface: "#1f1f27"
    readonly property color text: "#e8e8ea"
    readonly property color mutedText: Appearance.isTransparent ? "#b4b4bd" : "#8a8a92"
    // Of the icons of what is on without any use.
    readonly property color idle: Qt.alpha(text, 0.4)
    property color accent: Appearance.accent
    Behavior on accent { ColorAnimation { duration: 200 } }
    readonly property color warning: "#ff6b6b"
    readonly property color caution: "#f2c14e"
    // For the icons of what is listening or watching.
    readonly property color inUse: "#7fd99a"
    readonly property string fontFamily: "Inter Variable"
    readonly property int fontSize: 13
    readonly property int barHeight: 38
    readonly property int launcherWidth: 912
    readonly property int launcherHeight: 540
    readonly property int radius: 8

    // Battery levels go from 0 to 1. A normal one has no color of its own, so that it does not draw attention.
    readonly property real lowBattery: 0.15
    function batteryColor(level) {
        return level <= lowBattery ? warning : level <= 0.3 ? caution : text;
    }
    // Memory in use: from there on, the system starts to slow down.
    function memoryColor(level) {
        return level >= 0.95 ? warning : level >= 0.9 ? caution : text;
    }
    // Heat, where 1 is the limit at which the hardware slows down to protect itself. For an Intel processor (100 °C) they
    // are 80 and 90 °C, and for a Radeon RX 570 (94 °C), 75 and 85 °C: above what they reach in games with good cooling.
    readonly property real warmHeat: 0.8
    readonly property real hotHeat: 0.9
    function heatColor(level) {
        return level >= hotHeat ? warning : level >= warmHeat ? caution : text;
    }
}
