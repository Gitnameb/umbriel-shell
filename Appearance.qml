pragma Singleton
import QtQuick
import Quickshell

// Light or dark, accent color, transparency and blur, as chosen.
Singleton {
    id: root
    // In the lock screen, which is always dark and has nothing to tell Umbriel.
    property bool isLockScreen: false
    readonly property bool isLight: !isLockScreen && (Settings.theme === "light" || Settings.theme === "automatic" && !Sun.isDown)

    // All of them as light as the default one, so that they read well on dark and dark text reads well on them. None is
    // close to the yellow and red of the warnings. In the light theme, the same ones as dark as white text on them needs.
    readonly property var palette: isLight ? ({
        blue: "#3565d4", violet: "#7550d6", pink: "#bd3a89", orange: "#b3541a",
        green: "#2c7d3f", teal: "#127a72", sky: "#1b75aa", gray: "#5b606e"
    }) : ({
        blue: "#7aa3ff", violet: "#b497ff", pink: "#f28cc8", orange: "#f59b6c",
        green: "#79c98a", teal: "#4fc7b5", sky: "#5dbcec", gray: "#b4b8c4"
    })
    readonly property bool isAutomatic: Settings.accent === "automatic"
    readonly property string accent: isAutomatic ? fromWallpaper : palette[Settings.accent] ?? palette.blue
    readonly property string fromWallpaper: Settings.wallpaper === "" ? palette.blue : pick(quantizer.colors)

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
    // The most vivid of the main colors of the image, made as light as the ones of the palette.
    function pick(colors) {
        const chroma = c => Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
        const best = [...colors].sort((a, b) => chroma(b) - chroma(a))[0];
        if (!best || chroma(best) < 0.08) {
            return best ? palette.gray : palette.blue;
        }
        const linear = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        const luminance = c => 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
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
    // Umbriel's own color is the default one, so that one leaves its configuration alone.
    function sendAccent() {
        if (!Umbriel.isReady || !Settings.isLoaded || isLockScreen) {
            return;
        }
        for (const key of ["border.focused", "accent_primary", "overview.badge", "tab_bar.active"]) {
            if (Settings.accent !== "blue") {
                Umbriel.setConfig(`colors.${key}`, accent);
            } else if (saved.sent !== "") {
                Umbriel.unsetConfig(`colors.${key}`);
            }
        }
        saved.sent = Settings.accent === "blue" ? "" : accent;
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
    readonly property string wanted: `${Umbriel.isReady} ${Settings.isLoaded} ${accent} ${Settings.accent === "blue"}`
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
    PersistentProperties {
        id: saved
        reloadableId: "appearance"
        // The accent Umbriel has from here; empty for its own.
        property string sent: ""
    }
    ColorQuantizer {
        id: quantizer
        source: Settings.wallpaperUrl
        depth: 4
        rescaleSize: 64
    }
}
