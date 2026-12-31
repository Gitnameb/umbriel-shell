import QtQuick
import Quickshell

// Light or dark, always or by the time of day, and the themes that each person makes.
Column {
    id: root
    signal editing()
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
            glyph: "clock"
            title: Translations.t.byTheHour
            status: Translations.t.darkBetween.arg(Sun.hours.map(Sun.text).join(" – "))
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.myThemes }
        Repeater {
            model: ScriptModel { values: Themes.own; objectProp: "id" }
            ListRow {
                id: row
                required property var modelData
                required property int index
                width: parent.width
                first: index === 0
                last: false
                title: modelData.name
                readonly property var colors: Appearance.colorsOf(modelData)
                active: Settings.theme === modelData.id
                endGlyph: active ? "check" : ""
                hasOptions: true
                optionsGlyph: "pencil"
                glyph: "palette"
                glyphColor: "transparent"
                onClicked: Appearance.setTheme(modelData.id)
                // It is edited in use, to see it.
                onOptionsRequested: {
                    Appearance.setTheme(modelData.id);
                    root.editing();
                }
                // Its two colors.
                Rectangle {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    radius: 12
                    color: row.colors[0]
                    border { width: 1; color: Theme.mutedText }
                    Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: row.colors[1] }
                }
            }
        }
        ListRow {
            width: parent.width
            first: Themes.own.length === 0
            glyph: "plus"
            title: Translations.t.newTheme
            status: Themes.own.length === 0 ? Translations.t.newThemeAbout : ""
            onClicked: {
                Themes.create();
                root.editing();
            }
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
