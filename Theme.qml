pragma Singleton
import QtQuick
import Quickshell

// Colors and sizes for the whole shell. The colors follow Umbriel's.
Singleton {
    readonly property color background: "#141419"
    readonly property color surface: "#1f1f27"
    readonly property color highlight: "#32323e"
    readonly property color text: "#e8e8ea"
    readonly property color mutedText: "#8a8a92"
    readonly property color accent: "#7aa3ff"
    readonly property color warning: "#ff6b6b"
    readonly property color caution: "#f2c14e"
    readonly property color good: "#6fcf97"
    readonly property string fontFamily: "Inter Variable"
    readonly property int fontSize: 13
    readonly property int barHeight: 38
    readonly property int radius: 8

    // Battery level, from 0 to 1.
    function batteryColor(level) {
        return level <= 0.2 ? warning : level <= 0.5 ? caution : good;
    }
}
