import QtQuick

// Light or dark, always, by the time of day or by what is behind the text.
Column {
    id: root
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        component Option: ListRow {
            property string name: ""
            width: parent.width
            active: Settings.theme === name
            endGlyph: active ? "check" : ""
            onClicked: Appearance.setTheme(name)
        }
        Option { name: "dark"; last: false; glyph: "moon"; title: Translations.t.darkTheme }
        Option { name: "light"; first: false; last: false; glyph: "sun"; title: Translations.t.lightTheme }
        Option {
            name: "automatic"
            first: false
            last: false
            glyph: "clock"
            title: Translations.t.byTheHour
            status: Translations.t.darkBetween.arg(Sun.hours.map(Sun.text).join(" – "))
        }
        Option { name: "adaptive"; first: false; glyph: "palette"; title: Translations.t.adaptive; status: Translations.t.adaptiveAbout }
    }
    ListRow {
        width: parent.width
        title: Translations.t.themeInApps
        status: Translations.t.themeInAppsAbout
        hasSwitch: true
        checked: Settings.themeInApps
        onClicked: Settings.themeInApps = !checked
    }
}
