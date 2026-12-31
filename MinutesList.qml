import QtQuick

// Choice of a time of Settings.qml.
Column {
    id: root
    property string key: ""
    property var times: [1, 2, 5, 10, 15, 30, 0]
    // What applies now.
    property real current: Settings[key] ?? 0
    spacing: 2

    Repeater {
        model: root.times
        ListRow {
            required property int modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === root.times.length - 1
            title: modelData > 0 ? Translations.duration(modelData * 60) : Translations.t.never
            active: root.current === modelData
            endGlyph: active ? "check" : ""
            onClicked: Settings[root.key] = modelData
        }
    }
}
