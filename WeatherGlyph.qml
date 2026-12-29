// An icon of the weather, with its sun or moon in color.
Glyph {
    readonly property bool isNight: name.endsWith("moon") || name.endsWith("night")
    accentColor: isNight ? (Theme.isLight ? "#6c62ad" : "#f4e6ae") : Theme.isLight ? "#b87a00" : "#ffd257"
}
