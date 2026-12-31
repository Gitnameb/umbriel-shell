import QtQuick

// How everything looks: theme, wallpaper, accent color, transparency, and the shape and border of the bar.
Column {
    id: root
    signal pageRequested(string page)
    function setCustom(value) {
        Settings.customAccent = value;
        Settings.accent = value;
    }
    function setCustomTint(value) {
        Settings.customTint = value;
        Appearance.setTint(value);
    }
    // The ones of the wallpaper do not need the picker.
    readonly property bool isPickingAccent: Appearance.isCustom && !(Appearance.accentMode === "wallpaper" && Appearance.wallpaperColors.includes(Settings.accent))
    readonly property bool isPickingTint: Appearance.isCustomTint && !(Appearance.tintMode === "wallpaper" && Appearance.wallpaperColors.includes(Settings.tint))
    readonly property var modes: [
        { value: "palette", glyph: "palette", name: Translations.t.fromPalette },
        { value: "wallpaper", glyph: "image", name: Translations.t.pickFromWallpaper },
        { value: "automatic", glyph: "automatic", name: Translations.t.automaticFromWallpaper }
    ]
    spacing: 10

    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            glyph: Appearance.isLightTheme ? "sun" : "moon"
            title: Translations.t.theme
            status: Appearance.isAdaptive ? Translations.t.adaptive : Settings.theme === "automatic" ? Translations.t.byTheHour : Appearance.isLightTheme ? Translations.t.lightTheme : Translations.t.darkTheme
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("theme")
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "image"
            title: Translations.t.wallpaper
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("wallpaper")
        }
    }

    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.accentColor }
        ChoiceRow {
            width: parent.width
            last: false
            visible: Settings.wallpaper !== "" || value === "automatic"
            title: Translations.t.colors
            value: Appearance.accentMode
            options: root.modes
            onChosen: value => Appearance.setAccentMode(value)
        }
        Rectangle {
            visible: !Appearance.isAutomatic
            width: parent.width
            height: 56
            color: Theme.surface
            topLeftRadius: 4
            topRightRadius: 4
            bottomLeftRadius: 4
            bottomRightRadius: 4
            Row {
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: Appearance.accentMode === "wallpaper" && Appearance.wallpaperColors.length > 0 ? Appearance.wallpaperColors : Object.keys(Appearance.palette)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.apart(Appearance.palette[modelData] ?? Appearance.readable(modelData))
                        ring: Theme.text
                        chosen: Settings.accent === modelData
                        onClicked: Settings.accent = modelData
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    ring: Theme.text
                    chosen: root.isPickingAccent
                    // The first time it starts from the one there is.
                    onClicked: root.setCustom(Settings.customAccent || Appearance.accent)
                }
            }
        }
        Loader {
            active: root.isPickingAccent
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                // While it goes away, it can already be a name.
                value: Settings.accent.startsWith("#") ? Settings.accent : "#000000"
                note: Appearance.accent === Settings.accent ? "" : Appearance.isLight ? Translations.t.accentDarkened : Translations.t.accentLightened
                onPicked: value => root.setCustom(value)
            }
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.accentInText
            status: Translations.t.accentInTextAbout
            hasSwitch: true
            checked: Settings.accentInText
            onClicked: Settings.accentInText = !checked
        }
    }
    // Of the bar and the menus.
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.panelColor }
        ChoiceRow {
            width: parent.width
            last: false
            visible: Settings.wallpaper !== "" || value === "automatic"
            title: Translations.t.colors
            value: Appearance.tintMode
            options: root.modes
            onChosen: value => Appearance.setTintMode(value)
        }
        Rectangle {
            visible: !Appearance.isTintAutomatic
            width: parent.width
            height: 56
            color: Theme.surface
            topLeftRadius: 4
            topRightRadius: 4
            bottomLeftRadius: Appearance.tint !== "" ? 4 : 14
            bottomRightRadius: bottomLeftRadius
            Row {
                anchors.centerIn: parent
                // All of them in one line, also where the page is narrow.
                spacing: Math.min(6, Math.floor((parent.width - 12 - 11 * 32) / 10))
                ColorSwatch {
                    id: noTint
                    Tooltip { anchorItem: noTint; visible: noTint.hovered; text: Translations.t.noPanelColor }
                    swatch: Theme.highlight
                    ring: Theme.mutedText
                    glyph: "close"
                    chosen: Settings.tint === ""
                    onClicked: Appearance.setTint("")
                }
                ColorSwatch {
                    id: sameTint
                    Tooltip { anchorItem: sameTint; visible: sameTint.hovered; text: Translations.t.sameAsAccent }
                    swatch: Appearance.accent
                    ring: Theme.text
                    glyph: "link"
                    ink: Theme.background
                    chosen: Settings.tint === "accent"
                    onClicked: Appearance.setTint("accent")
                }
                Repeater {
                    model: Appearance.tintMode === "wallpaper" && Appearance.wallpaperColors.length > 0 ? Appearance.wallpaperColors : Object.keys(Appearance.tints)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.tints[modelData] ?? modelData
                        // The panel can be of the same color.
                        ring: Theme.text
                        chosen: Settings.tint === modelData
                        onClicked: Appearance.setTint(modelData)
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    ring: Theme.text
                    chosen: root.isPickingTint
                    // The first time it starts from the one there is.
                    onClicked: root.setCustomTint(Settings.customTint || Appearance.tint || Appearance.accent)
                }
            }
        }
        Loader {
            active: root.isPickingTint
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                value: Settings.tint.startsWith("#") ? Settings.tint : "#000000"
                note: Translations.t.panelColorNote
                onPicked: value => root.setCustomTint(value)
            }
        }
        QuickSlider {
            visible: Appearance.tint !== ""
            width: parent.width
            topLeftRadius: 4
            topRightRadius: 4
            glyph: "drop"
            title: Translations.t.intensity
            value: Appearance.tintLevel
            onMoved: newValue => Appearance.setTintLevel(newValue)
        }
    }
    QuickSlider {
        width: parent.width
        glyph: "transparency"
        title: Translations.t.transparency
        hasSwitch: true
        active: Appearance.isTransparent
        value: Appearance.transparency
        onMoved: newValue => Appearance.setTransparency(newValue)
        onToggled: Appearance.toggleTransparency()
    }
    QuickSlider {
        visible: Appearance.isTransparent
        width: parent.width
        glyph: "blur"
        title: Translations.t.blur
        hasSwitch: true
        active: Appearance.isBlurred
        value: Appearance.blur
        onMoved: newValue => Appearance.setBlur(newValue)
        onToggled: Appearance.toggleBlur()
    }
    Column {
        visible: Appearance.isTransparent
        width: parent.width
        spacing: 2
        component Behind: ListRow {
            property bool windows: false
            width: parent.width
            active: Settings.showWindowsBehind === windows
            endGlyph: active ? "check" : ""
            onClicked: Settings.showWindowsBehind = windows
        }
        Behind { last: false; title: Translations.t.showWallpaperBehind }
        Behind { first: false; windows: true; title: Translations.t.showWindowsBehind }
    }
    ListRow {
        visible: Appearance.isTransparent
        width: parent.width
        title: Translations.t.textShadow
        status: Translations.t.textShadowAbout
        hasSwitch: true
        checked: Settings.textShadow
        onClicked: Settings.textShadow = !checked
    }
    ChoiceRow {
        width: parent.width
        title: Translations.t.panelBorder
        value: Settings.panelBorder
        options: [
            { value: "subtle", glyph: "border-subtle", name: Translations.t.subtleBorder },
            { value: "glass", glyph: "border-glass", name: Translations.t.glassBorder },
            { value: "accent", glyph: "border-accent", name: Translations.t.accentBorder }
        ]
        onChosen: value => Settings.panelBorder = value
    }
    ChoiceRow {
        width: parent.width
        title: Translations.t.lyricsAlignment
        value: Settings.lyricsAlignment
        options: [
            { value: "left", glyph: "align-left", name: Translations.t.leftAligned },
            { value: "center", glyph: "align-center", name: Translations.t.centered }
        ]
        onChosen: value => Settings.lyricsAlignment = value
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.bar }
        ChoiceRow {
            width: parent.width
            title: Translations.t.barStyle
            value: Settings.barStyle
            options: [
                { value: "full", glyph: "bar-full", name: Translations.t.fullBar },
                { value: "floating", glyph: "bar-floating", name: Translations.t.floatingBar },
                { value: "islands", glyph: "bar-islands", name: Translations.t.barIslands }
            ]
            onChosen: value => Settings.barStyle = value
        }
    }
}
