import QtQuick

// Choice of rotation for a screen.
Column {
    id: root
    spacing: 2

    Repeater {
        model: Screens.rotations
        ListRow {
            required property string modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === Screens.rotations.length - 1
            title: Screens.rotationText(modelData)
            active: Screens.current?.transform === modelData
            endGlyph: active ? "check" : ""
            onClicked: Screens.setRotation(modelData)
        }
    }
}
