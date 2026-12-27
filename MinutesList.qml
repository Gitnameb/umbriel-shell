import QtQuick

// Choice of a time of Settings.qml.
Column {
    id: root
    property string key: ""
    readonly property var times: [1, 2, 5, 10, 15, 30, 0]
    spacing: 2

    Repeater {
        model: root.times
        ListRow {
            required property int modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === root.times.length - 1
            title: modelData > 0 ? `${modelData} min` : Translations.t.never
            active: Settings[root.key] === modelData
            endGlyph: active ? "check" : ""
            onClicked: Settings[root.key] = modelData
        }
    }
}
