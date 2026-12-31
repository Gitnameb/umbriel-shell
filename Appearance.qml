pragma Singleton
import QtQuick
import Quickshell

// Light or dark, accent color, transparency and blur, as chosen.
Singleton {
    id: root
    // In the lock screen, which is always dark and has nothing to tell Umbriel.
    property bool isLockScreen: false
    readonly property bool isLight: !isLockScreen && (Settings.theme === "light" || Settings.theme === "automatic" && !Sun.isDown)

    // In the order of the rainbow, with hues as far from each other as eight of them can be, and not too close to the yellow
    // and red of the warnings. Dark text reads well on them, and in the light theme, where they are darker, white text.
    readonly property var palette: isLight ? ({
        blue: "#2251c6", teal: "#06717a", green: "#247631", sand: "#736131",
        copper: "#a04917", rose: "#a91d60", violet: "#7530ae", gray: "#555861"
    }) : ({
        blue: "#6594fa", teal: "#56c4ca", green: "#75cc7c", sand: "#e1d09d",
        copper: "#ec915c", rose: "#e980b1", violet: "#b883e6", gray: "#b4b7bf"
    })
    readonly property bool isAutomatic: Settings.accent === "automatic"
    // Any other one, as "#rrggbb".
    readonly property bool isCustom: Settings.accent.startsWith("#")
    readonly property string accent: isAutomatic ? fromWallpaper : isCustom ? readable(Settings.accent) : palette[Settings.accent] ?? palette.blue
    readonly property string fromWallpaper: Settings.wallpaper === "" ? palette.blue : pick(quantizer.colors)

    // The color of the panels, or empty for none. Not in the lock screen, over the wallpaper.
    readonly property bool isCustomTint: Settings.tint.startsWith("#")
    readonly property string tint: isLockScreen ? "" : Settings.tint === "accent" ? accent : isCustomTint ? Settings.tint : palette[Settings.tint] ?? ""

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
    // The most vivid of the main colors of the image, made as light as the ones of the palette.
    function pick(colors) {
        const chroma = c => Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
        const best = [...colors].sort((a, b) => chroma(b) - chroma(a))[0];
        if (!best || chroma(best) < 0.08) {
            return best ? palette.gray : palette.blue;
        }
        const saturation = Math.max(0.5, Math.min(0.9, best.hslSaturation));
        let result = best;
        if (isLight) {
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
            Settings.transparencyLevel = root.transparency;
            Settings.blurLevel = blur;
        }
    }
    ColorQuantizer {
        id: quantizer
        source: Settings.wallpaperUrl
        depth: 4
        rescaleSize: 64
    }
}
