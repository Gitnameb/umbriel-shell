import QtQuick

// Light or dark, always or by the time of day.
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
            onClicked: Settings.theme = name
        }
        Option { name: "dark"; last: false; glyph: "moon"; title: Translations.t.darkTheme }
        Option { name: "light"; first: false; last: false; glyph: "sun"; title: Translations.t.lightTheme }
        Option {
            name: "automatic"
            first: false
            glyph: "clock"
            title: Translations.t.automatic
            status: Translations.t.darkBetween.arg(Sun.hours.map(Sun.text).join(" – "))
        }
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
