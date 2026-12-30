pragma Singleton
import QtQuick
import Quickshell

// Colors and sizes for the whole shell. The colors follow Umbriel's.
Singleton {
    readonly property bool isLight: Appearance.isLight
    readonly property color background: isLight ? "#f1f1f6" : "#141419"
    // Of the panels: the background, that lets what is behind through when there is transparency.
    readonly property color panel: Qt.alpha(background, Appearance.opacity)
    // Of the menus over a panel, darker or lighter to tell them apart. What is under them would be read without the background effect.
    readonly property color menuOverPanel: Appearance.isTransparent && Appearance.hasBackdrop ? Qt.alpha(background, (1 + Appearance.opacity) / 2) : solidSurface
    // The others are painted by PanelBorder.qml.
    readonly property int panelBorderWidth: Settings.panelBorder === "subtle" ? 1 : 0
    readonly property color panelBorder: Qt.alpha(isLight ? "#d3d4dd" : "#32323e", Appearance.opacity)
    // Over a panel: with transparency they only tint whatever shows through.
    readonly property color surface: !Appearance.isTransparent ? solidSurface : isLight ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(0.6, 0.6, 0.64, 0.09)
    readonly property color highlight: isLight ? (Appearance.isTransparent ? Qt.rgba(0.25, 0.25, 0.33, 0.15) : "#dcdde6")
        : Appearance.isTransparent ? Qt.rgba(0.6, 0.6, 0.64, 0.23) : "#32323e"
    // For what has no panel behind.
    readonly property color solidSurface: isLight ? "#ffffff" : "#1f1f27"
    readonly property color text: isLight ? "#1b1b21" : "#e8e8ea"
    readonly property color mutedText: Appearance.opacity < Appearance.faint ? Qt.tint(plainMutedText, Qt.alpha(text, 0.8 * (1 - Appearance.opacity / Appearance.faint))) : plainMutedText
    readonly property color plainMutedText: isLight ? (Appearance.isTransparent ? "#484953" : "#62636e") : Appearance.isTransparent ? "#b4b4bd" : "#8a8a92"
    // Of the icons of what is on without any use.
    readonly property color idle: Qt.alpha(text, 0.4)
    // Behind the tray: the icons of the programs are made for dark bars.
    readonly property color tray: isLight ? "#3a3a46" : highlight
    property color accent: Appearance.accent
    Behavior on accent { ColorAnimation { duration: 200 } }
    // For the texts and icons that are over a panel, where some accents are hard to read. Not for what is on only by its color.
    readonly property color accentText: Settings.accentInText ? accent : text
    readonly property color warning: isLight ? "#cc2b2b" : "#ff6b6b"
    readonly property color caution: isLight ? "#946200" : "#f2c14e"
    // For the icons of what is listening or watching.
    readonly property color inUse: isLight ? "#1c7f45" : "#7fd99a"
    // A bit further from the background than a color already is, such as when the mouse is over it.
    function raise(color, factor) {
        return !isLight ? Qt.lighter(color, factor) : color.a < 1 ? Qt.alpha(color, Math.min(1, color.a * factor)) : Qt.darker(color, 1 + (factor - 1) / 2);
    }
    // From one color to another; amount goes from 0 to 1.
    function mix(from, to, amount) {
        const at = name => from[name] + (to[name] - from[name]) * amount;
        return Qt.rgba(at("r"), at("g"), at("b"), at("a"));
    }
    readonly property string fontFamily: "Inter Variable"
    readonly property int fontSize: 13
    readonly property int barPanelHeight: 38
    // Between the bar and the edges of the screen, the same as between the windows and them.
    readonly property int barMargin: Settings.barStyle === "full" ? 0 : 8
    // What it takes from the screen.
    readonly property int barHeight: barPanelHeight + barMargin
    readonly property int launcherWidth: 912
    readonly property int launcherHeight: 492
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
