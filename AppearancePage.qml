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
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.accentFromWallpaper
            active: Appearance.isAutomatic
            hasSwitch: true
            checked: Appearance.isAutomatic
            // Turned off, it stays with the closest thing: the default color.
            onClicked: Settings.accent = Appearance.isAutomatic ? "blue" : "automatic"
        }
        Rectangle {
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
                    model: Object.keys(Appearance.palette)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.palette[modelData]
                        chosen: Settings.accent === modelData
                        onClicked: Settings.accent = modelData
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    swatch: Appearance.accent
                    chosen: Appearance.isCustom
                    // The first time it starts from the one there is.
                    onClicked: root.setCustom(Settings.customAccent || Appearance.accent)
                }
            }
        }
        Loader {
            active: Appearance.isCustom
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                value: Settings.accent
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
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.panelsFromWallpaper
            status: Translations.t.panelsFromWallpaperAbout
            active: Appearance.isTintAutomatic
            hasSwitch: true
            checked: Appearance.isTintAutomatic
            onClicked: Appearance.setTint(checked ? "" : "automatic")
        }
        Rectangle {
            width: parent.width
            height: 82
            color: Theme.surface
            topLeftRadius: 4
            topRightRadius: 4
            bottomLeftRadius: Appearance.tint !== "" ? 4 : 14
            bottomRightRadius: bottomLeftRadius
            Text {
                x: 16
                y: 12
                text: Translations.t.panelColor
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Text {
                anchors { right: parent.right; rightMargin: 16 }
                y: 13
                text: Settings.tint === "" ? Translations.t.noPanelColor : Settings.tint === "accent" ? Translations.t.sameAsAccent : ""
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Row {
                id: tints
                anchors.horizontalCenter: parent.horizontalCenter
                y: 38
                // All of them in one line, also where the page is narrow.
                spacing: Math.min(6, Math.floor((parent.width - 12 - 11 * 32) / 10))
                ColorSwatch {
                    swatch: Theme.highlight
                    ring: Theme.mutedText
                    glyph: "close"
                    chosen: Settings.tint === ""
                    onClicked: Appearance.setTint("")
                }
                ColorSwatch {
                    swatch: Appearance.accent
                    ring: Theme.text
                    glyph: "link"
                    ink: Theme.background
                    chosen: Settings.tint === "accent"
                    onClicked: Appearance.setTint("accent")
                }
                Repeater {
                    model: Object.keys(Appearance.tints)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.tints[modelData]
                        // The panel can be of the same color.
                        ring: Theme.text
                        chosen: Settings.tint === modelData
                        onClicked: Appearance.setTint(modelData)
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    ring: Theme.text
                    chosen: Appearance.isCustomTint
                    // The first time it starts from the one there is.
                    onClicked: root.setCustomTint(Settings.customTint || Appearance.tint || Appearance.accent)
                }
            }
        }
        Loader {
            active: Appearance.isCustomTint
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                value: Settings.tint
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
