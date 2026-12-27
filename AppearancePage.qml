import QtQuick

// Theme, accent color, transparency and blur.
Column {
    id: root
    signal pageRequested(string page)
    spacing: 10

    ListRow {
        width: parent.width
        glyph: Appearance.isLight ? "sun" : "moon"
        title: Translations.t.theme
        status: Settings.theme === "automatic" ? Translations.t.automatic : Appearance.isLight ? Translations.t.lightTheme : Translations.t.darkTheme
        endGlyph: "chevron-right"
        onClicked: root.pageRequested("theme")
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
            bottomLeftRadius: 14
            bottomRightRadius: 14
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
            }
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
}
