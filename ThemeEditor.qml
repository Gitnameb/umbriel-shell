import QtQuick

// The colors of one of the themes of this person.
Column {
    id: root
    readonly property var look: Themes.look
    signal removed()
    function setCustom(value) {
        Themes.change({ accent: value, customAccent: value });
    }
    function setCustomTint(value) {
        Themes.change({ tint: value, customTint: value });
    }
    // The ones of the wallpaper do not need the picker.
    readonly property bool isPickingAccent: Appearance.isCustom && !(Themes.modeOf("accent") === "wallpaper" && Appearance.wallpaperColors.includes(root.look.accent))
    readonly property bool isPickingTint: Appearance.isCustomTint && !(Themes.modeOf("tint") === "wallpaper" && Appearance.wallpaperColors.includes(root.look.tint))
    readonly property var modes: [
        { value: "palette", glyph: "palette", name: Translations.t.fromPalette },
        { value: "wallpaper", glyph: "image", name: Translations.t.pickFromWallpaper },
        { value: "automatic", glyph: "automatic", name: Translations.t.automaticFromWallpaper }
    ]
    spacing: 10

    EditRow {
        width: parent.width
        label: Translations.t.themeName
        value: root.look.name
        minimumLength: 1
        maximumLength: 30
        onEdited: text => Themes.change({ name: text })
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
            value: Themes.modeOf("accent")
            options: root.modes
            onChosen: value => Themes.setMode("accent", value)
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
                    model: Themes.modeOf("accent") === "wallpaper" && Appearance.wallpaperColors.length > 0 ? Appearance.wallpaperColors : Object.keys(Appearance.palette)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.apart(Appearance.palette[modelData] ?? Appearance.readable(modelData))
                        ring: Theme.text
                        chosen: root.look.accent === modelData
                        onClicked: Themes.change({ accent: modelData })
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    ring: Theme.text
                    chosen: root.isPickingAccent
                    // The first time it starts from the one there is.
                    onClicked: root.setCustom(root.look.customAccent || Appearance.accent)
                }
            }
        }
        Loader {
            active: root.isPickingAccent
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                // While it goes away, it can already be a name.
                value: root.look.accent.startsWith("#") ? root.look.accent : "#000000"
                note: Appearance.accent === root.look.accent ? "" : Appearance.isLight ? Translations.t.accentDarkened : Translations.t.accentLightened
                onPicked: value => root.setCustom(value)
            }
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.accentInText
            status: Translations.t.accentInTextAbout
            hasSwitch: true
            checked: root.look.accentInText
            onClicked: Themes.change({ accentInText: !checked })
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
            value: Themes.modeOf("tint")
            options: root.modes
            onChosen: value => Themes.setMode("tint", value)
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
                    chosen: root.look.tint === ""
                    onClicked: Themes.change({ tint: "" })
                }
                ColorSwatch {
                    id: sameTint
                    Tooltip { anchorItem: sameTint; visible: sameTint.hovered; text: Translations.t.sameAsAccent }
                    swatch: Appearance.accent
                    ring: Theme.text
                    glyph: "link"
                    ink: Theme.background
                    chosen: root.look.tint === "accent"
                    onClicked: Themes.change({ tint: "accent" })
                }
                Repeater {
                    model: Themes.modeOf("tint") === "wallpaper" && Appearance.wallpaperColors.length > 0 ? Appearance.wallpaperColors : Object.keys(Appearance.tints)
                    ColorSwatch {
                        required property string modelData
                        swatch: Appearance.tints[modelData] ?? modelData
                        // The panel can be of the same color.
                        ring: Theme.text
                        chosen: root.look.tint === modelData
                        onClicked: Themes.change({ tint: modelData })
                    }
                }
                ColorSwatch {
                    isRainbow: true
                    ring: Theme.text
                    chosen: root.isPickingTint
                    // The first time it starts from the one there is.
                    onClicked: root.setCustomTint(root.look.customTint || Appearance.tint || Appearance.accent)
                }
            }
        }
        Loader {
            active: root.isPickingTint
            visible: active
            width: parent.width
            sourceComponent: ColorPicker {
                value: root.look.tint.startsWith("#") ? root.look.tint : "#000000"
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
    // With one of the wallpaper or any other, the color says it all.
    ChoiceRow {
        visible: !Appearance.isTintAutomatic && !Appearance.isCustomTint
        width: parent.width
        title: Translations.t.basedOn
        value: root.look.base
        options: [
            { value: "dark", glyph: "moon", name: Translations.t.darkTheme },
            { value: "light", glyph: "sun", name: Translations.t.lightTheme },
            { value: "automatic", glyph: "clock", name: Translations.t.byTheHour }
        ]
        onChosen: value => Themes.change({ base: value })
    }
    ListRow {
        id: remover
        // The first press only asks.
        property bool isSure: false
        width: parent.width
        glyph: "trash"
        title: isSure ? Translations.t.deleteForSure : Translations.t.deleteTheme
        onClicked: {
            if (isSure) {
                Themes.remove();
                root.removed();
            } else {
                isSure = true;
                doubt.restart();
            }
        }
        Timer { id: doubt; interval: 4000; onTriggered: remover.isSure = false }
    }
}
