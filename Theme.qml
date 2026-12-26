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
    // Heat, where 1 is the limit at which the hardware slows down to protect itself. For an Intel processor (100 °C) they
    // are 80 and 90 °C, and for a Radeon RX 570 (94 °C), 75 and 85 °C: above what they reach in games with good cooling.
    readonly property real warmHeat: 0.8
    readonly property real hotHeat: 0.9
    function heatColor(level) {
        return level >= hotHeat ? warning : level >= warmHeat ? caution : text;
    }
}
