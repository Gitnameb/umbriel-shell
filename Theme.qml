pragma Singleton
import QtQuick
import Quickshell

// Colors and sizes for the whole shell. The colors follow Umbriel's.
Singleton {
    readonly property bool isLight: Appearance.isLight
    readonly property color background: isLight ? "#f1f1f6" : "#141419"
    // The color chosen for the panels, if any, and how much of it. What goes over them is a bit lighter or darker than it.
    readonly property bool isTinted: Appearance.tint !== ""
    readonly property real tintLevel: isTinted ? Appearance.tintLevel : 0
    function tinted(color, step) {
        if (!isTinted) {
            return color;
        }
        const mixed = mix(Qt.color(color), Qt.color(Appearance.tint || color), tintLevel);
        return step ? mix(mixed, Qt.color(step > 0 ? "#ffffff" : "#000000"), Math.abs(step) * tintLevel) : mixed;
    }
    // With transparency, the text may not have the color behind that it was chosen for: this one has to do by itself.
    function fit(color, alpha) {
        let result = color;
        const isFine = c => isLight ? Appearance.luminance(c) >= 0.2 : Appearance.luminance(c) <= 0.16;
        const hue = Math.max(0, color.hslHue);
        for (let lightness = color.hslLightness; !isFine(result) && lightness > 0 && lightness < 1; ) {
            lightness += isLight ? 0.01 : -0.01;
            result = Qt.hsla(hue, color.hslSaturation, lightness, 1);
        }
        return Qt.alpha(result, alpha);
    }
    // Of the panels: the background, that lets what is behind through when there is transparency.
    readonly property color panel: Qt.alpha(isTinted ? Appearance.panelColor : background, Appearance.opacity)
    // Of the menus over a panel: the same, unless what is under them would be read for not having a background effect.
    readonly property color menuOverPanel: Appearance.isTransparent && !Appearance.hasBackdrop ? solidSurface : panel
    // The others are painted by PanelBorder.qml.
    readonly property int panelBorderWidth: Settings.panelBorder === "subtle" ? 1 : 0
    readonly property color panelBorder: Qt.alpha(tinted(isLight ? "#d3d4dd" : "#32323e", isLight ? -0.2 : 0.2), Appearance.opacity)
    // Over a panel: with transparency they only tint whatever shows through.
    readonly property color surface: !Appearance.isTransparent ? solidSurface
        : isTinted ? fit(solidSurface, isLight ? 0.45 + 0.4 * tintLevel : 0.12 + 0.6 * tintLevel)
        : isLight ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(0.6, 0.6, 0.64, 0.09)
    readonly property color highlight: isLight ? (Appearance.isTransparent ? Qt.rgba(0.25, 0.25, 0.33, 0.15) : tinted("#dcdde6", -0.15))
        : Appearance.isTransparent ? Qt.rgba(0.6, 0.6, 0.64, 0.23) : tinted("#32323e", 0.2)
    // For what has no panel behind.
    readonly property color solidSurface: tinted(isLight ? "#ffffff" : "#1f1f27", isLight ? 0.3 : 0.08)
    // Over a strong color it has to be as far from it as it can.
    readonly property color text: mix(Qt.color(isLight ? "#1b1b21" : "#e8e8ea"), Qt.color(isLight ? "#000000" : "#ffffff"), tintLevel)
    readonly property color mutedText: isTinted ? quietText
        : Appearance.opacity < Appearance.faint ? Qt.tint(plainMutedText, Qt.alpha(text, 0.8 * (1 - Appearance.opacity / Appearance.faint))) : plainMutedText
    // Over a color: the text mixed with it, as far from the main one as it can be read. Without a color the main one has a contrast of 15 and
    // this one of 5.4; a color in the middle leaves less room for both.
    readonly property color quietText: {
        const behind = Qt.alpha(solidSurface, 1);
        const contrast = color => {
            const [a, b] = [Appearance.luminance(color) + 0.05, Appearance.luminance(behind) + 0.05];
            return Math.max(a, b) / Math.min(a, b);
        };
        const goal = Math.max(Appearance.isTransparent ? 4.5 : 3.6, Math.pow(contrast(text), 0.62));
        let result = text;
        for (let amount = 0.02; amount < 0.8; amount += 0.02) {
            const quieter = mix(text, behind, amount);
            if (contrast(quieter) < goal) {
                break;
            }
            result = quieter;
        }
        return result;
    }
    // With another color behind, it needs to be further from it.
    readonly property bool isUneven: Appearance.isTransparent || isTinted
    readonly property color plainMutedText: isLight ? (isUneven ? "#484953" : "#62636e") : isUneven ? "#b4b4bd" : "#8a8a92"
    // Of the icons of what is on without any use.
    readonly property color idle: Qt.alpha(text, 0.4)
    // Behind the tray: the icons of the programs are made for dark bars.
    readonly property color tray: isLight ? "#3a3a46" : highlight
    property color accent: Appearance.accent
    Behavior on accent { ColorAnimation { duration: 200 } }
    // For the texts and icons that are over a panel, where some accents are hard to read. Not for what is on only by its color.
    readonly property color accentText: Appearance.look.accentInText ? accent : text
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
    // As islands there is no panel to see: as tall as the largest ones, for them to be as far from everything as the windows are.
    readonly property int barPanelHeight: Settings.barStyle === "islands" ? 34 : 38
    // Between the bar and the edges of the screen, the same as between the windows and them.
    readonly property int barMargin: Settings.barStyle === "full" ? 0 : 8
    // What it takes from the screen.
    readonly property int barHeight: barPanelHeight + barMargin
    readonly property int launcherWidth: 800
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
