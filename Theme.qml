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
    readonly property string fontFamily: "Inter Variable"
    readonly property int fontSize: 13
    readonly property int barHeight: 38
    readonly property int radius: 8

    // Battery levels go from 0 to 1. A normal one has no color of its own, so that it does not draw attention.
    readonly property real lowBattery: 0.15
    function batteryColor(level) {
        return level <= lowBattery ? warning : level <= 0.3 ? caution : text;
    }
    // Heat, where 1 is the limit of the hardware. Working hard is normal: only what comes close has a color.
    function heatColor(level) {
        return level >= 0.94 ? warning : level >= 0.85 ? caution : text;
    }
}
