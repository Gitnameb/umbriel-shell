import QtQuick

// Row that chooses one of the values of an option of Umbriel.
ListRow {
    property string key: ""
    property string value: ""

    active: UmbrielSettings.value(key) === value
    endGlyph: active ? "check" : ""
    onClicked: UmbrielSettings.set(key, value)
}
