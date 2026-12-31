pragma Singleton
import QtQuick
import Quickshell

// Light or dark, accent color, transparency and blur, as chosen.
Singleton {
    id: root
    // In the lock screen, which is always dark and has nothing to tell Umbriel.
    property bool isLockScreen: false
    // How the shell is drawn: as the theme says, unless the color of the panels is too light or too dark for its text.
    readonly property bool isLight: tint === "" || isAdaptive ? isLightTheme : opacity * luminance(panelColor) + (1 - opacity) * (isLightTheme ? 0.88 : 0.01) > 0.15
    readonly property bool isLightTheme: !isLockScreen && (isAdaptive && adaptiveLight >= 0 ? adaptiveLight > 0.15 : isLightBase)
    // The theme without what is behind the text. When it adapts, the one there was before.
    readonly property string baseTheme: Settings.theme === "adaptive" ? Settings.themeBefore : Settings.theme
    readonly property bool isLightBase: !isLockScreen && (baseTheme === "light" || baseTheme === "automatic" && !Sun.isDown)

    // As light or dark as what the text has behind: the color of the panels and, through them or without one, the wallpaper.
    readonly property bool isAdaptive: Settings.theme === "adaptive" && !isLockScreen
    // From 0 to 1, or -1 while the image is not read yet.
    readonly property real wallpaperLight: Settings.wallpaper === "" ? 0.01 : quantizer.colors.length === 0 ? -1
        : quantizer.colors.reduce((sum, color) => sum + luminance(color), 0) / quantizer.colors.length
    readonly property real adaptiveLight: tint !== "" && opacity === 1 ? luminance(Qt.color(tint)) : wallpaperLight < 0 ? -1
        : tint === "" ? wallpaperLight : opacity * luminance(Qt.color(tint)) + (1 - opacity) * wallpaperLight
    // Choosing a color makes the theme adapt to it, until another theme is chosen by hand. Without color, it goes back.
    function setTint(value) {
        if (value !== "" && Settings.tint === "" && Settings.theme !== "adaptive") {
            Settings.themeBefore = Settings.theme;
            Settings.isThemeBorrowed = true;
            Settings.theme = "adaptive";
        } else if (value === "" && Settings.isThemeBorrowed) {
            Settings.isThemeBorrowed = false;
            Settings.theme = Settings.themeBefore;
        }
        Settings.tint = value;
    }
    function setTheme(name) {
        if (name === "adaptive" && Settings.theme !== "adaptive") {
            Settings.themeBefore = Settings.theme;
        }
        Settings.isThemeBorrowed = false;
        Settings.theme = name;
    }

    // In the order of the rainbow, with hues as far from each other as eight of them can be, and not too close to the yellow
    // and red of the warnings. Dark text reads well on them, and in the light theme, where they are darker, white text.
    readonly property var darkColors: ({
        blue: "#2251c6", teal: "#06717a", green: "#247631", sand: "#736131",
        copper: "#a04917", rose: "#a91d60", violet: "#7530ae", gray: "#555861"
    })
    readonly property var brightColors: ({
        blue: "#6594fa", teal: "#56c4ca", green: "#75cc7c", sand: "#e1d09d",
        copper: "#ec915c", rose: "#e980b1", violet: "#b883e6", gray: "#b4b7bf"
    })
    readonly property var palette: isLight ? darkColors : brightColors
    readonly property bool isAutomatic: Settings.accent === "automatic"
    // Any other one, as "#rrggbb".
    readonly property bool isCustom: Settings.accent.startsWith("#")
    readonly property string accent: isAutomatic ? fromWallpaper : isCustom ? readable(Settings.accent) : palette[Settings.accent] ?? palette.blue
    readonly property string fromWallpaper: Settings.wallpaper === "" ? palette.blue : pick(quantizer.colors, isLight)

    // The color of the panels, or empty for none. Not in the lock screen, over the wallpaper. Of the palette, the ones that the
    // text of the theme reads well on, which are not those of the accent; the accent stands out from its own for it.
    readonly property var tints: isLightBase ? brightColors : darkColors
    readonly property bool isCustomTint: Settings.tint.startsWith("#")
    readonly property bool isTintAutomatic: Settings.tint === "automatic"
    readonly property string tint: isLockScreen ? "" : isTintAutomatic ? tintFromWallpaper : isCustomTint ? Settings.tint : Settings.tint !== "accent" ? tints[Settings.tint] ?? ""
        : isCustom ? Settings.accent : isAutomatic && Settings.wallpaper !== "" ? pick(quantizer.colors, !isLightBase) : tints[Settings.accent] ?? tints.blue
    // When the theme adapts, it is as light or dark as the image itself.
    readonly property bool isTintDark: isAdaptive ? wallpaperLight <= 0.18 : !isLightBase
    readonly property string tintFromWallpaper: Settings.wallpaper === "" ? (isTintDark ? "#23263a" : "#c6cadd") : quantizer.colors.length === 0 ? "" : pickCalm(quantizer.colors, isTintDark)
    // From 0 to 1, where it is the very color that was chosen. Kept here while it changes, and saved when it settles.
    property real tintLevel: Settings.tintLevel
    readonly property color panelColor: blend(isLightTheme ? "#f1f1f6" : "#141419", tint, tintLevel)
    function blend(from, to, amount) {
        const a = Qt.color(from);
        const b = Qt.color(to || from);
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
    }
    function setTintLevel(value) {
        // With nothing of it, it would look as a choice that does not work.
        tintLevel = Math.max(0.05, value);
        saveDelay.restart();
    }

    readonly property bool isTransparent: Settings.transparency
    // From 0 to 1. Kept here while it changes, and saved when it settles.
    property real transparency: Settings.transparencyLevel
    // Down to nothing: how well the text reads is up to who chooses it.
    // With less than this, TextShadow.qml makes up for it.
    readonly property real faint: 0.5
    readonly property bool hasTextShadow: Settings.textShadow && opacity < faint
    readonly property real opacity: isTransparent ? 0.95 * (1 - transparency) : 1

    readonly property bool isBlurred: isTransparent && Settings.blur
    // Umbriel only draws the wallpaper over the windows as a blur, so without it that is the slightest one.
    readonly property bool hasBackdrop: isBlurred || isTransparent && !Settings.showWindowsBehind
    property real blur: Settings.blurLevel
    // As Umbriel measures it. With less than 2, it can leave out the wallpaper.
    readonly property int blurRadius: Math.round(2 + 12 * blur)

    function toggleTransparency() {
        Settings.transparency = !isTransparent;
    }
    function setTransparency(value) {
        transparency = value;
        saveDelay.restart();
        if (!isTransparent) {
            toggleTransparency();
        }
    }
    function toggleBlur() {
        Settings.blur = !Settings.blur;
    }
    function setBlur(value) {
        blur = value;
        saveDelay.restart();
        if (!Settings.blur) {
            toggleBlur();
        }
    }
    function luminance(color) {
        const linear = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }
    // The same one, or as little lighter or darker as it takes to tell it from the background and to read what is written on it.
    function readable(value) {
        const color = Qt.color(value);
        const isFine = c => isLight ? luminance(c) <= 0.3 : luminance(c) >= 0.18;
        let result = color;
        for (let lightness = color.hslLightness; !isFine(result) && lightness >= 0 && lightness <= 1; ) {
            lightness += isLight ? -0.01 : 0.01;
            result = Qt.hsla(Math.max(0, color.hslHue), color.hslSaturation, lightness, 1);
        }
        return result.toString();
    }
    function chroma(color) {
        return Math.max(color.r, color.g, color.b) - Math.min(color.r, color.g, color.b);
    }
    // How far two hues are, from 0 to 0.5.
    function hueDistance(a, b) {
        const distance = Math.abs(a.hslHue - b.hslHue);
        return Math.min(distance, 1 - distance);
    }
    // The hue that is seen the most in the image, for something as big as the panels: quiet, and deep or pale. Each of the
    // colors stands for as much of the image as the others, so it is the one with the most of them around, by how vivid they are.
    function pickCalm(colors, isDark) {
        const colored = [...colors].filter(color => chroma(color) >= 0.06);
        const weight = color => colored.reduce((sum, other) => sum + chroma(other) * Math.max(0, 1 - hueDistance(color, other) / 0.09), 0);
        const best = colored.sort((a, b) => weight(b) - weight(a))[0];
        const hue = best ? best.hslHue : 0;
        const saturation = !best ? 0 : isDark ? Math.max(0.25, Math.min(0.5, best.hslSaturation)) : Math.max(0.3, Math.min(0.65, best.hslSaturation));
        const goal = isDark ? 0.035 : 0.58;
        let result = Qt.hsla(hue, saturation, 0.02, 1);
        for (let lightness = 0.02; lightness < 0.95 && luminance(result) < goal; lightness += 0.01) {
            result = Qt.hsla(hue, saturation, lightness, 1);
        }
        return result.toString();
    }
    // The most vivid of the main colors of the image, made as light as the ones of the palette, or as dark.
    function pick(colors, isDark) {
        const palette = isDark ? darkColors : brightColors;
        const vivid = [...colors].sort((a, b) => chroma(b) - chroma(a));
        // Of another hue than the panels, if there is one, to stand out from them.
        const panel = isTintAutomatic || isCustomTint || tints[Settings.tint] ? Qt.color(tint || "black") : null;
        const best = panel && chroma(panel) >= 0.06 ? vivid.find(color => chroma(color) >= 0.15 && hueDistance(color, panel) >= 0.12) ?? vivid[0] : vivid[0];
        if (!best || chroma(best) < 0.08) {
            return best ? palette.gray : palette.blue;
        }
        const saturation = Math.max(0.5, Math.min(0.9, best.hslSaturation));
        let result = best;
        if (isDark) {
            for (let lightness = 0.5; lightness > 0.2; lightness -= 0.01) {
                result = Qt.hsla(best.hslHue, saturation, lightness, 1);
                if (luminance(result) <= 0.17) {
                    break;
                }
            }
            return result.toString();
        }
        for (let lightness = 0.66; lightness < 0.9; lightness += 0.01) {
            result = Qt.hsla(best.hslHue, saturation, lightness, 1);
            if (luminance(result) >= 0.4) {
                break;
            }
        }
        return result.toString();
    }
    function sendAccent() {
        if (!Umbriel.isReady || !Settings.isLoaded || isLockScreen) {
            return;
        }
        for (const key of ["border.focused", "accent_primary", "overview.badge", "tab_bar.active"]) {
            Umbriel.setConfig(`colors.${key}`, accent);
        }
    }

    function sendBlur() {
        if (!Umbriel.isReady) {
            sentBlur = {};
            return;
        }
        if (!Settings.isLoaded || !hasBackdrop || isLockScreen) {
            return;
        }
        const values = {
            optimized: !Settings.showWindowsBehind,
            // Only in this edit of Umbriel: in the original, menus always show what is behind.
            layer_popups_optimized: !Settings.showWindowsBehind,
            passes: isBlurred ? 3 : 1,
            radius: isBlurred ? blurRadius : 2,
            // Umbriel tints it a little, which has to go away with the rest of the color.
            brightness: 1 - 0.1 * opacity,
            contrast: 1 - 0.1 * opacity,
            saturation: 1 + 0.1 * opacity,
            noise: 0.02 * opacity
        };
        for (const key in values) {
            if (sentBlur[key] !== values[key]) {
                Umbriel.setConfig(`appearance.blur.${key}`, values[key]);
            }
        }
        sentBlur = values;
    }

    // What Umbriel already has.
    property var sentBlur: ({})
    readonly property string wantedBlur: [Umbriel.isReady, Settings.isLoaded, hasBackdrop, isBlurred, blurRadius, opacity, Settings.showWindowsBehind].join()
    // Not restarted, so that it also changes while the slider moves.
    onWantedBlurChanged: blurDelay.start()
    readonly property string wanted: `${Umbriel.isReady} ${Settings.isLoaded} ${accent}`
    onWantedChanged: sendDelay.restart()
    Component.onCompleted: {
        sendDelay.restart();
        blurDelay.start();
    }
    // Once, when everything it depends on has changed.
    Timer { id: sendDelay; interval: 50; onTriggered: root.sendAccent() }
    Timer { id: blurDelay; interval: 50; onTriggered: root.sendBlur() }
    Timer {
        id: saveDelay
        interval: 500
        onTriggered: {
            const blur = root.blur;
            const tintLevel = root.tintLevel;
            Settings.transparencyLevel = root.transparency;
            Settings.blurLevel = blur;
            Settings.tintLevel = tintLevel;
        }
    }
    ColorQuantizer {
        id: quantizer
        source: Settings.wallpaperUrl
        depth: 4
        rescaleSize: 64
    }
}
