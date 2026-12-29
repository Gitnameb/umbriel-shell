import QtQuick

// An icon of the weather, with its sun, moon, drops, flakes or lightning in color. The fog lets see what it covers.
Glyph {
    id: root
    readonly property string kind: name.slice(8)
    accentColor: {
        if (kind.startsWith("fog"))
            return Qt.alpha(kind === "fog-frost" ? (Theme.isLight ? "#5fa9cc" : "#9fdcff") : Theme.isLight ? "#8d94a6" : "#a3abbd", 0.8);
        if (kind === "moon" || kind.endsWith("night"))
            return Theme.isLight ? "#6c62ad" : "#f4e6ae";
        // Its drops are as small as a pixel in the bar, so they are lighter.
        if (kind.startsWith("drizzle"))
            return Theme.isLight ? "#1f6fc4" : "#a9dcff";
        if (kind.startsWith("rain") || kind.startsWith("showers"))
            return Theme.isLight ? "#1f6fc4" : "#7cc4ff";
        if (kind.startsWith("snow"))
            return Theme.isLight ? "#2f83ab" : "#b4e6ff";
        return Theme.isLight ? "#b87a00" : "#ffd257";
    }

    Loader {
        active: root.kind.endsWith("frozen")
        sourceComponent: Ice { size: root.size }
    }
}
