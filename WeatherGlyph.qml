// An icon of the weather, with its sun, moon, drops, flakes or lightning in color.
Glyph {
    readonly property string kind: name.slice(8)
    accentColor: {
        if (kind === "moon" || kind.endsWith("night"))
            return Theme.isLight ? "#6c62ad" : "#f4e6ae";
        if (kind === "drizzle" || kind.startsWith("rain"))
            return Theme.isLight ? "#1f6fc4" : "#7cc4ff";
        if (kind.startsWith("snow"))
            return Theme.isLight ? "#2f83ab" : "#b4e6ff";
        return Theme.isLight ? "#b87a00" : "#ffd257";
    }
}
